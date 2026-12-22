import 'dart:io';

import 'package:dreamfloor/models/alert.dart';
import 'package:dreamfloor/models/app_user.dart';
import 'package:dreamfloor/models/order.dart';
import 'package:dreamfloor/models/position.dart';
import 'package:dreamfloor/models/strategy_config.dart';
import 'package:dreamfloor/models/wallet.dart';
import 'package:dreamfloor/repositories/account_repository.dart';
import 'package:dreamfloor/repositories/alert_repository.dart';
import 'package:dreamfloor/repositories/backtest_repository.dart';
import 'package:dreamfloor/services/api_client.dart';
import 'package:dreamfloor/services/database_helper.dart';
import 'package:dreamfloor/services/firebase_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Firestore kept in Maps, one set of documents per user id.
class FakeCloud implements FirebaseService {
  final portfolios = <String, Map<String, dynamic>>{};
  final strategies = <String, Map<String, Map<String, dynamic>>>{};
  bool offline = false;
  bool wrongPassword = false;
  final deletions = <String>[]; // what was deleted, in order

  @override
  Future<bool> reauthenticate(String? password) async {
    if (wrongPassword) throw AccountException('Wrong email or password.');
    return true;
  }

  @override
  Future<void> deleteCloudData(String uid) async {
    deletions.add('data');
    portfolios.remove(uid);
  }

  @override
  Future<void> deleteUser() async => deletions.add('login');

  // Members that these tests never call.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  AppUser? currentUser;

  @override
  bool get isReady => true;

  @override
  Future<Map<String, dynamic>?> loadPortfolio(String uid) async {
    if (offline) throw AccountException('No connection.');
    return portfolios[uid];
  }

  @override
  Future<void> savePortfolio(String uid, Map<String, dynamic> data) async =>
      portfolios[uid] = data;

  @override
  Future<List<Map<String, dynamic>>> loadStrategies(String uid) async => [
    ...?strategies[uid]?.values,
  ];

  @override
  Future<void> saveStrategy(
    String uid,
    String id,
    Map<String, dynamic> data,
  ) async => (strategies[uid] ??= {})[id] = data;

  @override
  Future<void> deleteStrategy(String uid, String id) async =>
      strategies[uid]?.remove(id);

  @override
  Future<void> saveProfile(AppUser user) async {}

  @override
  Future<void> sendPendingWrites() async {}

  final alerts = <String, Map<String, Map<String, dynamic>>>{};

  @override
  Future<List<Map<String, dynamic>>> loadAlerts(String uid) async => [
    ...?alerts[uid]?.values,
  ];

  @override
  Future<void> saveAlert(
    String uid,
    String id,
    Map<String, dynamic> data,
  ) async => (alerts[uid] ??= {})[id] = data;

  @override
  Future<void> deleteAlert(String uid, String id) async =>
      alerts[uid]?.remove(id);

  final progress = <String, Map<String, dynamic>>{};

  @override
  Future<Map<String, dynamic>?> loadProgress(String uid) async => progress[uid];

  @override
  Future<void> saveProgress(String uid, Map<String, dynamic> data) async =>
      progress[uid] = data;

  @override
  Future<void> signOut() async => currentUser = null;
}

void main() {
  final db = DatabaseHelper.instance;
  late Directory folder;
  late FakeCloud cloud;
  late AccountRepository account;

  const ali = AppUser(uid: 'ali', email: 'ali@example.com');
  const sara = AppUser(uid: 'sara', email: 'sara@example.com');

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('dreamfloor_account');
    await databaseFactory.setDatabasesPath(folder.path);
    cloud = FakeCloud();
    account = AccountRepository(cloud, db);
  });

  tearDown(() async {
    await db.close();
    folder.deleteSync(recursive: true);
  });

  Future<void> logIn(AppUser user) async {
    cloud.currentUser = user;
    await account.restore(user);
  }

  BacktestRepository backtests() =>
      BacktestRepository(ApiClient.instance, db, cloud: account);

  StrategyConfig strategy(String name) => StrategyConfig(
    name: name,
    type: 'buyAndHold',
    params: const {},
    createdAt: DateTime(2026, 1, 1),
  );

  test('a new account uploads what is on the phone', () async {
    await db.updateWallet(Wallet(balance: 500));
    await db.insertStrategy(strategy('Mine'));
    await logIn(ali);

    expect(cloud.portfolios['ali']!['balance'], 500);
    expect(cloud.strategies['ali']!.values.single['name'], 'Mine');
    expect(await account.isRestored(ali), isTrue);
  });

  test('another user starts fresh, and coming back restores', () async {
    await logIn(ali);
    await db.updateWallet(Wallet(balance: 500));
    await db.insertPosition(
      Position(symbol: 'BTCUSDT', quantity: 2, averagePrice: 100),
    );
    await account.portfolioChanged();
    await backtests().saveStrategy(strategy('Ali only'));

    await logIn(sara);
    expect((await db.fetchWallet())!.balance, Wallet.startingBalance);
    expect(await db.fetchPositions(), isEmpty);
    expect(await db.fetchStrategies(), isEmpty);
    expect(cloud.strategies['sara'], isNull);

    await logIn(ali);
    expect((await db.fetchWallet())!.balance, 500);
    expect((await db.fetchPositions()).single.quantity, 2);
    expect((await db.fetchStrategies()).single.name, 'Ali only');
  });

  test('a newer cloud copy wins and cancels waiting orders', () async {
    await logIn(ali);
    await db.insertOrder(
      Order(
        symbol: 'BTCUSDT',
        side: OrderSide.buy,
        type: OrderType.limit,
        quantity: 1,
        price: 100,
        createdAt: DateTime(2026),
        status: OrderStatus.pending,
      ),
    );
    await logIn(ali); // nothing changed, so the order stays
    expect((await db.fetchOrders()).single.status, OrderStatus.pending);

    cloud.portfolios['ali'] = {'balance': 50, 'positions': <dynamic>[]};
    await logIn(ali);
    expect((await db.fetchWallet())!.balance, 50);
    expect((await db.fetchOrders()).single.status, OrderStatus.cancelled);
  });

  test('editing and deleting a strategy reaches the cloud', () async {
    await logIn(ali);
    final repository = backtests();
    await repository.saveStrategy(strategy('First'));
    final saved = (await repository.loadStrategies()).single;
    await repository.saveStrategy(
      StrategyConfig(
        id: saved.id,
        name: 'Renamed',
        type: saved.type,
        params: saved.params,
        createdAt: saved.createdAt,
      ),
    );
    expect(cloud.strategies['ali']!.values.single['name'], 'Renamed');

    await repository.deleteStrategy(saved.id!);
    expect(cloud.strategies['ali'], isEmpty);
  });

  test('alerts follow the account; favourites are cleared', () async {
    await logIn(ali);
    final repository = AlertRepository(db, cloud: account);
    final saved = await repository.add(
      Alert(
        symbol: 'BTCUSDT',
        targetPrice: 100,
        isAbove: true,
        createdAt: DateTime(2026),
      ),
    );
    await repository.update(saved.triggered());
    await db.insertFavourite('ETHUSDT');
    expect(cloud.alerts['ali']!.values.single['isActive'], 0);

    await logIn(sara);
    expect(await db.fetchAlerts(), isEmpty);
    expect(await db.fetchFavourites(), isEmpty);

    await logIn(ali);
    final restored = (await db.fetchAlerts()).single;
    expect(restored.isActive, isFalse);

    await repository.delete(restored);
    expect(cloud.alerts['ali'], isEmpty);
  });

  test('a failed download changes nothing on the phone', () async {
    await logIn(ali);
    await db.updateWallet(Wallet(balance: 500));
    cloud.offline = true;

    await expectLater(logIn(sara), throwsA(isA<AccountException>()));
    expect((await db.fetchWallet())!.balance, 500);
    expect(await account.isRestored(ali), isTrue);
  });

  test('deleting the account removes cloud, login and phone data', () async {
    await logIn(ali);
    await db.updateWallet(Wallet(balance: 500));
    await db.insertStrategy(strategy('Mine'));

    expect(await account.deleteAccount('secret1'), isTrue);
    expect(cloud.deletions, ['data', 'login']);
    expect((await db.fetchWallet())!.balance, Wallet.startingBalance);
    expect(await db.fetchStrategies(), isEmpty);
    expect(await db.fetchOwner(), isNull);
  });

  test('a wrong password deletes nothing', () async {
    await logIn(ali);
    await db.updateWallet(Wallet(balance: 500));
    cloud.wrongPassword = true;

    await expectLater(
      account.deleteAccount('nope'),
      throwsA(isA<AccountException>()),
    );
    expect(cloud.deletions, isEmpty);
    expect((await db.fetchWallet())!.balance, 500);
  });

  test('an old version 1 database gains the account table', () async {
    final old = await databaseFactory.openDatabase(
      '${folder.path}/${DatabaseHelper.fileName}',
      options: OpenDatabaseOptions(
        version: 1,
        // The one table of version 1 that later versions change.
        onCreate: (db, version) => db.execute(
          'CREATE TABLE positions (symbol TEXT PRIMARY KEY, '
          'quantity REAL NOT NULL, averagePrice REAL NOT NULL)',
        ),
      ),
    );
    await old.rawInsert("INSERT INTO positions VALUES ('BTCUSDT', 1, 100)");
    await old.close();

    expect(await db.fetchOwner(), isNull);
    // The holding survives the upgrade, with no targets.
    final kept = (await db.fetchPositions()).single;
    expect(kept.quantity, 1);
    expect(kept.stopLoss, isNull);
  });
}
