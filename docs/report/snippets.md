# Key code excerpts

Short excerpts from the final code, with the comments that are in the source. Some lines are
left out (marked `// ...`) to keep each one short; the file and line numbers say where the full
code is. All paths are under `lib/` unless shown otherwise.

---

## 1. Trading engine: placing and filling an order

`engine/trading_engine.dart`, lines 96–175. Pure Dart, unit-tested in `test/trading_engine_test.dart`.
The engine never changes anything itself: it returns a `TradeResult` (new order, wallet and
position) that the repository then saves.

```dart
static const feeRate = 0.001; // 0.1% of the order value

TradeResult placeOrder({
  required String symbol,
  required OrderSide side,
  required OrderType type,
  required double quantity,
  required double marketPrice,
  double? limitPrice,
  required Wallet wallet,
  required Position? position,
  required List<Order> pending,
  required DateTime now,
}) {
  if (!quantity.isFinite || quantity <= 0) {
    throw OrderRejected('Enter an amount above zero.');
  }
  // ...
  if (side == OrderSide.buy) {
    final available = availableBalance(wallet, pending);
    if (buyCost(quantity, price) > available + _moneyTolerance) {
      throw OrderRejected('Not enough balance for this order.');
    }
  } else {
    final available = availableQuantity(symbol, position, pending);
    if (quantity > available + _coinTolerance) {
      throw OrderRejected('You do not have that many coins to sell.');
    }
  }

  final order = Order(symbol: symbol, side: side, type: type,
      quantity: quantity, price: price, createdAt: now);
  // A limit order whose price is not reached yet waits as "pending".
  final waits =
      type == OrderType.limit && !isReachable(side, limitPrice!, marketPrice);
  if (waits) return TradeResult(order: order);

  return fill(order, wallet: wallet, position: position);
}

/// Carries out an order at its price: moves the money and the coins.
TradeResult fill(Order order, {required Wallet wallet, required Position? position}) {
  final held = position?.quantity ?? 0;
  final average = position?.averagePrice ?? 0;
  double balance;
  double quantity;
  var newAverage = average;

  if (order.side == OrderSide.buy) {
    balance = wallet.balance - buyCost(order.quantity, order.price);
    quantity = held + order.quantity;
    // Weighted average: total paid for all coins / number of coins.
    newAverage = (held * average + order.quantity * order.price) / quantity;
  } else {
    balance = wallet.balance + sellProceeds(order.quantity, order.price);
    quantity = held - order.quantity; // selling keeps the average
  }
  // ...
}
```

---

## 2. Backtest loop with next-candle-open logic

`engine/backtest_engine.dart`, lines 72–122. The key rule: a signal is made from candle *i−1*'s
close but traded at candle *i*'s **open**, so the backtest never uses a price it could not have
known (no look-ahead). A test checks that later candles never change earlier signals.

```dart
BacktestRun simulate(BacktestRequest request, Strategy strategy) {
  final candles = request.candles;
  final signals = strategy.signals(candles); // polymorphism: any Strategy

  var cash = request.startBalance;
  var coins = 0.0;
  var spent = 0.0; // cash used by the open trade
  Candle? entry; // the candle where the open trade bought
  final equity = <double>[];
  final trades = <BacktestTrade>[];

  // sell(candle, price) records a BacktestTrade and turns the coins into cash
  // ...

  for (var i = request.startIndex; i < candles.length; i++) {
    final candle = candles[i];
    // No look-ahead: the signal from the previous candle's close is acted
    // on at this candle's opening price.
    final signal = i == 0 ? Signal.hold : signals[i - 1];

    if (signal == Signal.buy && coins == 0) {
      spent = cash;
      coins = _trading.buyQuantity(cash, candle.open); // all in, fee paid
      entry = candle;
      cash = 0;
    } else if (signal == Signal.sell && coins > 0) {
      sell(candle, candle.open);
    }
    equity.add(cash + coins * candle.close);
  }

  // Close a position that is still open, so its result (and fee) counts.
  if (coins > 0) {
    sell(candles.last, candles.last.close);
    equity.last = cash;
  }
  // ... max drawdown, Sharpe ratio
}
```

The whole run happens off the UI thread with `compute(runBacktest, request)`
(`viewmodels/deeper_level_view_model.dart`, line 23).

---

## 3. The abstract `Strategy` class

`strategies/strategy.dart`, the base of the six strategies (abstraction, inheritance, polymorphism).

```dart
/// What a strategy wants to do after seeing a candle.
enum Signal { buy, sell, hold }

/// Abstraction: every strategy answers the same question, "given these
/// candles, what would you do after each one?". The backtest engine only
/// knows this class, so it works with any subclass (polymorphism).
abstract class Strategy {
  /// How many earlier candles it needs before its signals mean something.
  int get warmup;

  /// One signal per candle. Signal i may only use candles 0 to i, because a
  /// real trader cannot see the future.
  List<Signal> signals(List<Candle> candles);

  /// Indicator lines drawn over the price, by name. Most strategies override
  /// this or [panelLines]; by default there is nothing to draw.
  Map<String, List<double?>> priceLines(List<Candle> candles) => const {};

  /// Lines with their own scale (such as RSI), drawn in a panel below.
  Map<String, List<double?>> panelLines(List<Candle> candles) => const {};
}
```

---

## 4. `StrategyFactory` (factory method pattern)

`strategies/strategy_factory.dart`, lines 101–140. The rest of the app stores a strategy as a type
name and a map of numbers; only the factory knows which class to build.

```dart
static Strategy create(String type, Map<String, num> params) {
  final problem = validate(type, params);
  if (problem != null) throw ArgumentError(problem);
  // Missing settings fall back to the defaults.
  final p = {...defaultsOf(type), ...params};

  switch (type) {
    case 'smaCrossover':
      return SmaCrossoverStrategy(
        fast: p['fast']!.toInt(),
        slow: p['slow']!.toInt(),
      );
    case 'emaCrossover':
      return EmaCrossoverStrategy(fast: p['fast']!.toInt(), slow: p['slow']!.toInt());
    case 'macd':
      return MacdStrategy(
        fast: p['fast']!.toInt(),
        slow: p['slow']!.toInt(),
        signal: p['signal']!.toInt(),
      );
    // ... 'rsi', 'bollinger', 'buyAndHold'
  }
}
```

---

## 5. `BinanceCandleAdapter` (adapter pattern)

`adapters/binance_candle_adapter.dart`, complete. Unit-tested in `test/binance_candle_adapter_test.dart`.

```dart
/// Adapter pattern: Binance sends each candle as a plain array, for example
/// [openTime, "open", "high", "low", "close", "volume", closeTime, ...].
/// This class converts that shape into the app's Candle model, so the rest of
/// the app never depends on Binance's format.
class BinanceCandleAdapter {
  Candle adapt(List<dynamic> row) {
    return Candle(
      openTime: DateTime.fromMillisecondsSinceEpoch(row[0] as int),
      open: double.parse(row[1] as String),
      high: double.parse(row[2] as String),
      low: double.parse(row[3] as String),
      close: double.parse(row[4] as String),
      volume: double.parse(row[5] as String),
    );
  }

  /// Converts the whole response, which is a list of those arrays.
  List<Candle> adaptAll(List<dynamic> rows) {
    return rows.map((row) => adapt(row as List<dynamic>)).toList();
  }
}
```

---

## 6. `DatabaseHelper` singleton and versioned schema

`services/database_helper.dart`, lines 14–45 and 78–83. One instance, one open database, raw SQL.

```dart
/// The only class that talks to SQLite.
/// Singleton pattern: everything uses [DatabaseHelper.instance], so the
/// database file is opened once.
class DatabaseHelper {
  DatabaseHelper._(); // private constructor: nobody else can make one

  static final DatabaseHelper instance = DatabaseHelper._();

  Future<Database>? _database;

  /// Opens the database the first time, then returns the same one.
  Future<Database> get database => _database ??= _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), fileName);
    // onCreate only runs when the file does not exist yet (first launch).
    // onUpgrade runs when an older install has a lower version number.
    return openDatabase(
      path,
      version: 5,
      onCreate: _createTables,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createAccountTable(db);
        if (oldVersion < 3) await _createFavouritesTable(db);
        if (oldVersion < 4) await _upgradeToTradingDepth(db);
        if (oldVersion < 5) await _createProgressTables(db);
      },
    );
  }

  // DDL example. CHECK (id = 1) means there can only ever be one wallet.
  //   CREATE TABLE wallet (
  //     id INTEGER PRIMARY KEY CHECK (id = 1),
  //     balance REAL NOT NULL
  //   )
}
```

---

## 7. App lifecycle observer

`views/widgets/lifecycle_watcher.dart`, lines 30–55. Android's activity lifecycle (onPause/onStop,
onResume) reaches Flutter as `AppLifecycleState`; prices stream only while the app is visible.

```dart
@override
void initState() {
  super.initState();
  _prices = context.read<LivePriceViewModel>(); // also starts the socket
  _lock = context.read<LockViewModel>();
  WidgetsBinding.instance.addObserver(this); // start receiving changes
}

@override
void dispose() {
  WidgetsBinding.instance.removeObserver(this);
  super.dispose();
}

@override
void didChangeAppLifecycleState(AppLifecycleState state) {
  if (state == AppLifecycleState.resumed) {
    context.read<AlertViewModel>().reload(); // fired in the background?
    _prices.resume();   // reopens the WebSocket
    _lock.onForeground(); // locks if we were away long enough
  } else if (state != AppLifecycleState.inactive) {
    _prices.pause();    // hidden, paused or detached: close the socket
    _lock.onBackground();
  }
}
```

`LivePriceViewModel.pause()` closes the socket and saves the last prices to SQLite, so the app
shows them (with the "Offline" banner if needed) until the stream is back.

---

## 8. Live price stream with reconnect (backoff)

`services/price_socket.dart`, lines 57–123.

```dart
/// Exponential backoff: wait 1, 2, 4, 8, 16, then 30 seconds.
static Duration backoff(int failures) =>
    Duration(seconds: min(1 << min(failures, 5), 30));

void _open() {
  final connection = _openConnection(uri);
  _subscription = connection.messages.listen(
    _onMessage,
    onError: (_) => _drop(),
    onDone: _drop, // the server closed the connection
  );
  _expectMessage();
}

// Binance sends every second, so a long silence means the line is dead
// even if nothing reported an error.
void _expectMessage() {
  _silenceTimer?.cancel();
  _silenceTimer = Timer(const Duration(seconds: 15), _drop);
}

/// The connection was lost: close it and try again after a wait.
void _drop() {
  _close();
  if (!_wanted) return;
  _retryTimer = Timer(backoff(_failures++), _open);
}
```

---

## 9. Route guard (in place of a "PremiumGate")

There is **no `PremiumGate`** in Dreamfloor: the app has no paid or premium features. The gate the
app does have is the **route guard**, which keeps every main screen behind login and email
verification. `app/route_guard.dart`:

```dart
/// Wraps a protected screen: it is only built for a signed-in user.
/// watch() rebuilds the guard when that changes, so logging in or out swaps
/// the screen without any navigation code.
class RouteGuard extends StatelessWidget {
  const RouteGuard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    if (auth.isSignedIn) return child;
    if (auth.needsVerification) return const VerifyEmailScreen();
    if (auth.isStarting) {
      return const Scaffold(body: SafeArea(child: DetailSkeleton()));
    }
    return const LoginScreen();
  }
}
```

Every protected route is wrapped in it, e.g. `kick: (context) => const RouteGuard(child: KickScreen())`
in `app/routes.dart`.

---

## 10. Firestore security rules

`firestore.rules` (project root). Each user reaches only their own data; the leaderboard is
readable by every signed-in user, but each line can only be written by its owner and only with
four checked fields.

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Each signed-in user can read and write only their own documents.
    match /users/{uid}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }

    // The weekly leaderboard: every signed-in user can read it, but each can
    // only write their own line, and only with these fields. A username
    // cannot contain "@", so an email address cannot be published.
    match /leaderboard/{uid} {
      allow read: if request.auth != null;
      allow create, update: if request.auth != null && request.auth.uid == uid
        && request.resource.data.keys().hasOnly(
          ['username', 'week', 'returnPercent', 'updatedAt'])
        && request.resource.data.username is string
        && request.resource.data.username.matches('^[A-Za-z0-9_]{3,20}$')
        && request.resource.data.week is string
        && request.resource.data.returnPercent is number;
      allow delete: if request.auth != null && request.auth.uid == uid;
    }
  }
}
```
