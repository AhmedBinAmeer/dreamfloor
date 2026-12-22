import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dreamfloor/services/battery_service.dart';
import 'package:dreamfloor/models/portfolio_summary.dart';
import 'package:dreamfloor/models/leaderboard_entry.dart';
import 'package:dreamfloor/repositories/leaderboard_repository.dart';
import 'package:dreamfloor/repositories/home_widget_repository.dart';
import 'package:dreamfloor/models/progress.dart';
import 'package:dreamfloor/repositories/progress_repository.dart';
import 'package:dreamfloor/models/user_profile.dart';
import 'package:dreamfloor/repositories/lock_repository.dart';
import 'package:dreamfloor/repositories/profile_repository.dart';
import 'package:dreamfloor/services/avatar_picker.dart';
import 'package:dreamfloor/services/biometric_service.dart';

import 'package:dreamfloor/repositories/settings_repository.dart';
import 'package:dreamfloor/engine/trading_engine.dart';
import 'package:dreamfloor/models/alert.dart';
import 'package:dreamfloor/repositories/alert_repository.dart';
import 'package:dreamfloor/repositories/favourites_repository.dart';
import 'package:dreamfloor/models/journal_entry.dart';
import 'package:dreamfloor/repositories/journal_repository.dart';
import 'package:dreamfloor/services/exchange_rate_service.dart';
import 'package:dreamfloor/services/notification_service.dart';
import 'package:dreamfloor/services/shake_detector.dart';
import 'package:dreamfloor/services/share_service.dart';
import 'package:dreamfloor/models/app_user.dart';
import 'package:dreamfloor/repositories/account_repository.dart';
import 'package:dreamfloor/repositories/cloud_sync.dart';
import 'package:dreamfloor/services/firebase_service.dart';
import 'package:dreamfloor/models/candle.dart';
import 'package:dreamfloor/models/order.dart';
import 'package:dreamfloor/models/strategy_config.dart';
import 'package:dreamfloor/models/position.dart';
import 'package:dreamfloor/models/wallet.dart';
import 'package:dreamfloor/repositories/trading_repository.dart';
import 'package:dreamfloor/models/ticker.dart';
import 'package:dreamfloor/repositories/backtest_repository.dart';
import 'package:dreamfloor/repositories/market_repository.dart';
import 'package:dreamfloor/services/api_client.dart';
import 'package:dreamfloor/services/connectivity_service.dart';
import 'package:dreamfloor/services/price_socket.dart';

/// Stands in for the real repository and returns made-up prices.
class FakeMarketRepository implements MarketRepository {
  bool fail = false; // set to true to act as if there is no internet
  int candleFetches = 0;
  List<Ticker> cached = []; // what an earlier launch would have saved

  final List<Ticker> saved = []; // live prices written to the cache

  @override
  Future<List<double>> fetchSparkline(String symbol) async {
    if (fail) throw ApiException('No connection');
    return [95, 98, 97, 100];
  }

  @override
  Future<List<double>> cachedSparkline(String symbol) async => [];

  @override
  Future<void> saveTicker(Ticker ticker) async => saved.add(ticker);

  @override
  Future<List<Ticker>> cachedWatchlist([Set<String> extra = const {}]) async =>
      cached;

  @override
  Future<List<String>> fetchCoins() async {
    if (fail) throw ApiException('No connection');
    return ['ADAUSDT', 'BTCUSDT', 'DOGEUSDT', 'ETHUSDT'];
  }

  @override
  Future<List<String>> cachedCoins() async => [];

  @override
  Future<List<Candle>> cachedCandles(
    String symbol, {
    String interval = '1h',
    int limit = 100,
  }) async => [];

  @override
  Future<Ticker> fetchTicker(String symbol) async {
    if (fail) throw ApiException('No connection');
    return Ticker(
      symbol: symbol,
      price: 100,
      changePercent: 1.5,
      high: 110,
      low: 90,
      volume: 1000,
    );
  }

  @override
  Future<List<Ticker>> fetchWatchlist([Set<String> extra = const {}]) {
    return Future.wait(
      {...MarketRepository.watchlist, ...extra}.map(fetchTicker),
    );
  }

  @override
  Future<List<Candle>> fetchCandles(
    String symbol, {
    String interval = '1h',
    int limit = 100,
  }) async {
    candleFetches++;
    return [
      Candle(
        openTime: DateTime(2026, 1, 1),
        open: 95,
        high: 105,
        low: 94,
        close: 100,
        volume: 10,
      ),
    ];
  }
}

/// Stands in for the phone's network state.
class FakeConnectivityService implements ConnectivityService {
  FakeConnectivityService({this.online = true});

  bool online;
  final _changes = StreamController<bool>.broadcast();

  /// Acts like the user turning the network on or off.
  void change(bool value) {
    online = value;
    _changes.add(value);
  }

  @override
  Future<bool> isOnline() async => online;

  @override
  Stream<bool> get onlineChanges => _changes.stream;
}

/// Keeps the portfolio in memory instead of SQLite.
class FakeTradingRepository implements TradingRepository {
  @override
  CloudSync? get cloud => null;

  Wallet wallet = Wallet();
  final Map<String, Position> positions = {};
  final List<Order> pending = [];

  @override
  Future<Wallet> loadWallet() async => wallet;

  @override
  Future<Map<String, Position>> loadPositions() async => Map.of(positions);

  @override
  Future<List<Order>> loadPendingOrders() async => List.of(pending);

  @override
  Future<void> saveTrade(TradeResult trade) async {
    if (trade.order.status == OrderStatus.pending) {
      pending.add(trade.order);
    } else {
      // The real database marks the row filled, so it is no longer pending.
      pending.removeWhere((o) => o.createdAt == trade.order.createdAt);
      filled.add(trade.order);
    }
    wallet = trade.wallet ?? wallet;
    final position = trade.position;
    if (position != null) positions[position.symbol] = position;
  }

  @override
  Future<void> cancelOrder(Order order) async => pending.remove(order);

  @override
  Future<void> saveTargets(Position position) async =>
      positions[position.symbol] = position;

  final List<Order> filled = [];

  @override
  Future<List<Order>> loadHistory() async => List.of(filled.reversed);

  @override
  Future<void> reset() async {
    wallet = Wallet();
    positions.clear();
    pending.clear();
    filled.clear();
  }
}

/// A pretend Binance: tests push prices into it and can cut the line.
class FakeSocketServer {
  int opened = 0;
  int closed = 0;
  StreamController<dynamic>? _messages;

  SocketConnection open(Uri uri) {
    opened++;
    final messages = StreamController<dynamic>();
    _messages = messages;
    return SocketConnection(messages.stream, () => closed++);
  }

  PriceSocket socket() => PriceSocket(MarketRepository.watchlist, open: open);

  void send(String symbol, double price) {
    _messages!.add(
      jsonEncode({
        'stream': '${symbol.toLowerCase()}@ticker',
        'data': {
          's': symbol,
          'c': '$price',
          'P': '1.5',
          'h': '110',
          'l': '90',
          'v': '1000',
        },
      }),
    );
  }

  void drop() => _messages!.close(); // the server hangs up
}

/// Strategies in memory, and made-up history: prices that rise every candle.
class FakeBacktestRepository implements BacktestRepository {
  @override
  CloudSync? get cloud => null;

  final List<StrategyConfig> strategies = [];
  var _nextId = 1;

  @override
  Future<List<StrategyConfig>> loadStrategies() async => List.of(strategies);

  @override
  Future<void> saveStrategy(StrategyConfig s) async {
    final saved = StrategyConfig(
      id: s.id ?? _nextId++,
      name: s.name,
      type: s.type,
      params: s.params,
      createdAt: s.createdAt,
    );
    strategies.removeWhere((old) => old.id == saved.id);
    strategies.add(saved);
  }

  @override
  Future<void> deleteStrategy(int id) async =>
      strategies.removeWhere((s) => s.id == id);

  @override
  Future<List<Candle>> history(
    String symbol,
    String interval,
    Duration length,
    DateTime from,
    DateTime to,
  ) async {
    return [
      for (var i = 0; i < 300; i++) // more than any warm-up
        Candle(
          openTime: from.add(length * i),
          open: 100.0 + i,
          high: 101.0 + i,
          low: 99.0 + i,
          close: 100.5 + i,
          volume: 1,
        ),
    ];
  }
}

/// An account that is already signed in unless a test says otherwise.
class FakeAccountRepository implements AccountRepository {
  FakeAccountRepository({bool signedIn = true})
    : currentUser = signedIn ? _ali : null;

  static const _ali = AppUser(uid: 'u1', email: 'ali@example.com', name: 'Ali');

  @override
  Future<void> progressSaved(Progress progress) async {}

  @override
  AppUser? currentUser;

  @override
  Future<AppUser> signIn(String email, String password) async {
    if (password != 'secret1') {
      throw AccountException('Wrong email or password.');
    }
    return currentUser = _ali;
  }

  @override
  Future<AppUser> register(String name, String email, String password) async =>
      currentUser = AppUser(
        uid: 'u2',
        email: email,
        name: name,
        emailVerified: false,
      );

  bool linkClicked = false; // has the verification email been opened?
  final resets = <String>[]; // addresses that asked for a password reset
  bool deleted = false;

  @override
  Future<AppUser?> signInWithGoogle() async => currentUser = _ali;

  @override
  Future<void> sendPasswordReset(String email) async => resets.add(email);

  @override
  Future<void> sendVerification() async {}

  @override
  Future<AppUser> reloadUser() async => currentUser = AppUser(
    uid: currentUser!.uid,
    email: currentUser!.email,
    emailVerified: linkClicked,
  );

  @override
  Future<void> changePassword(String current, String next) async {}

  @override
  Future<bool> deleteAccount(String? password) async {
    if (password != 'secret1') {
      throw AccountException('Wrong email or password.');
    }
    currentUser = null;
    return deleted = true;
  }

  @override
  Future<void> signOut() async => currentUser = null;

  int resumed = 0; // times the waiting uploads were restarted

  @override
  void resumeUploads() => resumed++;

  @override
  Future<bool> isRestored(AppUser user) async => true;

  @override
  Future<void> restore(AppUser user) async {}

  @override
  Future<void> portfolioChanged() async {}

  @override
  Future<void> strategySaved(StrategyConfig strategy) async {}

  @override
  Future<void> strategyDeleted(StrategyConfig strategy) async {}

  @override
  Future<void> alertSaved(Alert alert) async {}

  @override
  Future<void> alertDeleted(Alert alert) async {}
}

/// Alerts in memory instead of SQLite.
class FakeAlertRepository implements AlertRepository {
  final List<Alert> alerts = [];
  var _nextId = 1;

  @override
  CloudSync? get cloud => null;

  @override
  Future<List<Alert>> load() async => List.of(alerts);

  @override
  Future<Alert> add(Alert alert) async {
    final saved = alert.withId(_nextId++);
    alerts.insert(0, saved);
    return saved;
  }

  @override
  Future<void> update(Alert alert) async =>
      alerts[alerts.indexWhere((a) => a.id == alert.id)] = alert;

  @override
  Future<void> delete(Alert alert) async =>
      alerts.removeWhere((a) => a.id == alert.id);
}

class FakeFavouritesRepository implements FavouritesRepository {
  final Set<String> symbols = {};

  @override
  Future<Set<String>> load() async => Set.of(symbols);

  @override
  Future<void> add(String symbol) async => symbols.add(symbol);

  @override
  Future<void> remove(String symbol) async => symbols.remove(symbol);
}

/// Remembers the notifications instead of showing them.
class FakeNotificationService implements NotificationService {
  bool allowed = true;
  final List<String> shown = [];
  var permissionRequests = 0;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return allowed;
  }

  @override
  Future<void> show(
    int id,
    String title,
    String body, {
    ({String id, String name}) channel = NotificationService.priceAlerts,
  }) async => shown.add(body);
}

/// Settings kept in memory. The introduction counts as already seen.
class FakeSettingsRepository implements SettingsRepository {
  @override
  String themeName = 'dark';
  @override
  String languageCode = 'en';
  @override
  Future<void> saveLanguageCode(String code) async => languageCode = code;
  @override
  bool priceAlerts = true;
  @override
  bool orderFills = true;
  @override
  bool shakeToRefresh = true;
  @override
  bool onboardingDone = true;

  @override
  bool signedIn = false;
  @override
  Future<void> saveSignedIn(bool on) async => signedIn = on;

  @override
  bool showPkr = false;
  @override
  double pkrRate = 0;

  @override
  Future<void> saveShowPkr(bool on) async => showPkr = on;
  @override
  Future<void> savePkrRate(double rate) async => pkrRate = rate;
  @override
  Future<void> saveThemeName(String name) async => themeName = name;
  @override
  Future<void> savePriceAlerts(bool on) async => priceAlerts = on;
  @override
  Future<void> saveOrderFills(bool on) async => orderFills = on;
  @override
  Future<void> saveShakeToRefresh(bool on) async => shakeToRefresh = on;
  @override
  Future<void> saveOnboardingDone() async => onboardingDone = true;
}

/// A shake happens when the test says so.
class FakeShakeDetector implements ShakeDetector {
  final _shakes = StreamController<void>.broadcast();

  void shake() => _shakes.add(null);

  @override
  Stream<void> get shakes => _shakes.stream;
}

class FakeShareService implements ShareService {
  String? text;

  @override
  Future<void> shareText(String text, {String? subject}) async =>
      this.text = text;

  String? fileName;
  String? fileContents;

  @override
  Future<void> shareFile(String fileName, String contents) async {
    this.fileName = fileName;
    fileContents = contents;
  }
}

/// The App PIN kept in memory, unhashed.
class FakeLockRepository implements LockRepository {
  final pins = <String, String>{};
  final biometric = <String>{};
  var _wrong = 0;

  @override
  bool hasPin(String uid) => pins.containsKey(uid);

  @override
  bool usesBiometrics(String uid) => biometric.contains(uid);

  @override
  Future<void> savePin(String uid, String pin) async => pins[uid] = pin;

  @override
  Future<void> setBiometrics(String uid, bool on) async =>
      on ? biometric.add(uid) : biometric.remove(uid);

  @override
  Future<int?> checkPin(String uid, String pin) async =>
      pins[uid] == pin ? null : LockRepository.maxTries - ++_wrong;

  @override
  Future<void> remove(String uid) async {
    pins.remove(uid);
    biometric.remove(uid);
  }
}

/// A finger that is accepted or refused as the test chooses.
class FakeBiometricService implements BiometricService {
  bool accepts = false;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<bool> authenticate() async => accepts;
}

class FakeProfileRepository implements ProfileRepository {
  String username = '';

  @override
  Future<UserProfile> load(String uid) async => UserProfile(username: username);

  @override
  Future<Uint8List?> loadAvatar(String uid, UserProfile profile) async => null;

  @override
  Future<void> saveUsername(String uid, String name) async => username = name;

  @override
  Future<void> saveAvatar(String uid, Uint8List bytes) async {}

  @override
  Future<void> deleteAvatarFile(String uid) async {}

  @override
  Future<Directory> Function() get folder => throw UnimplementedError();
}

class FakeAvatarPicker implements AvatarPicker {
  @override
  Future<Uint8List?> pick({required bool fromCamera}) async => null;
}

/// The trade journal in memory.
class FakeJournalRepository implements JournalRepository {
  final entries = <int, JournalEntry>{};

  @override
  Future<Map<int, JournalEntry>> load() async => Map.of(entries);

  @override
  Future<void> save(JournalEntry entry) async => entries[entry.orderId] = entry;

  @override
  Future<void> delete(int orderId) async => entries.remove(orderId);
}

/// A rate that never needs the internet.
class FakeExchangeRateService implements ExchangeRateService {
  double? rate = 280;

  @override
  Future<double?> fetchPkrPerUsd() async => rate;
}

class FakeProgressRepository implements ProgressRepository {
  Progress saved = const Progress();

  @override
  Future<Progress> load() async => saved;

  @override
  Future<void> save(Progress progress) async => saved = progress;

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Remembers what the home screen widget would show.
class FakeHomeWidgetRepository implements HomeWidgetRepository {
  PortfolioSummary? saved; // null: cleared, or never filled

  @override
  Future<void> save(PortfolioSummary summary, DateTime now) async =>
      saved = summary;

  @override
  Future<void> clear() async => saved = null;
}

/// The battery is low when the test says so.
class FakeBatteryService implements BatteryService {
  final changes = StreamController<bool>.broadcast();

  @override
  Stream<bool> get lowBattery => changes.stream;

  @override
  Future<bool> isSaveMode() async => false;
}

class FakeLeaderboardRepository implements LeaderboardRepository {
  String username = 'ali_trades';
  SocialRecord record = const SocialRecord();
  final entries = <String, LeaderboardEntry>{
    'u9': const LeaderboardEntry(
      uid: 'u9',
      username: 'sara',
      returnPercent: 2.5,
    ),
  };

  @override
  Future<SocialRecord> loadRecord(String uid) async => record;

  @override
  Future<void> saveRecord(String uid, SocialRecord record) async =>
      this.record = record;

  @override
  Future<String> loadUsername(String uid) async => username;

  @override
  Future<List<LeaderboardEntry>> loadWeek(String week) async =>
      entries.values.toList();

  @override
  Future<void> publish(LeaderboardEntry entry, String week) async =>
      entries[entry.uid] = entry;

  @override
  Future<void> remove(String uid) async => entries.remove(uid);
}
