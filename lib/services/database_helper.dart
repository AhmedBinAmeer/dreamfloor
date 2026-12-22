import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/alert.dart';
import '../models/candle.dart';
import '../models/journal_entry.dart';
import '../models/order.dart';
import '../models/position.dart';
import '../models/progress.dart';
import '../models/strategy_config.dart';
import '../models/ticker.dart';
import '../models/wallet.dart';

/// The only class that talks to SQLite.
/// Singleton pattern: everything uses [DatabaseHelper.instance], so the
/// database file is opened once.
class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static const fileName = 'dreamfloor.db';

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

  Future<void> close() async {
    final open = _database;
    _database = null;
    if (open != null) await (await open).close();
  }

  // ---------- DDL: create the tables ----------

  Future<void> _createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE candles (
        symbol TEXT NOT NULL,
        interval TEXT NOT NULL,
        openTime INTEGER NOT NULL,
        open REAL NOT NULL,
        high REAL NOT NULL,
        low REAL NOT NULL,
        close REAL NOT NULL,
        volume REAL NOT NULL,
        PRIMARY KEY (symbol, interval, openTime)
      )''');
    await db.execute('''
      CREATE TABLE tickers (
        symbol TEXT PRIMARY KEY,
        price REAL NOT NULL,
        changePercent REAL NOT NULL,
        high REAL NOT NULL,
        low REAL NOT NULL,
        volume REAL NOT NULL
      )''');
    // CHECK (id = 1) means there can only ever be one wallet.
    await db.execute('''
      CREATE TABLE wallet (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        balance REAL NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        symbol TEXT NOT NULL,
        side TEXT NOT NULL,
        type TEXT NOT NULL,
        quantity REAL NOT NULL,
        price REAL NOT NULL,
        createdAt INTEGER NOT NULL,
        status TEXT NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE positions (
        symbol TEXT PRIMARY KEY,
        quantity REAL NOT NULL,
        averagePrice REAL NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE strategies (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        params TEXT NOT NULL,
        createdAt INTEGER NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE alerts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        symbol TEXT NOT NULL,
        targetPrice REAL NOT NULL,
        isAbove INTEGER NOT NULL,
        isActive INTEGER NOT NULL,
        createdAt INTEGER NOT NULL
      )''');

    await _createAccountTable(db);
    await _createFavouritesTable(db);
    await _upgradeToTradingDepth(db);
    await _createProgressTables(db);

    // First launch: give the user their virtual money.
    await db.rawInsert('INSERT INTO wallet (id, balance) VALUES (1, ?)', [
      Wallet.startingBalance,
    ]);
  }

  // Added in version 2: whose data this is (one row at most).
  Future<void> _createAccountTable(Database db) {
    return db.execute('''
      CREATE TABLE account (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        ownerUid TEXT NOT NULL
      )''');
  }

  // Added in version 3: the favourite coins.
  Future<void> _createFavouritesTable(Database db) {
    return db.execute('CREATE TABLE favourites (symbol TEXT PRIMARY KEY)');
  }

  // Added in version 4: targets on positions, the list of tradable coins and
  // the trade journal. ALTER TABLE adds columns and keeps the existing rows.
  Future<void> _upgradeToTradingDepth(Database db) async {
    await db.execute('ALTER TABLE positions ADD COLUMN stopLoss REAL');
    await db.execute('ALTER TABLE positions ADD COLUMN takeProfit REAL');
    await db.execute('CREATE TABLE coins (symbol TEXT PRIMARY KEY)');
    await db.execute('''
      CREATE TABLE journal (
        orderId INTEGER PRIMARY KEY,
        mood TEXT NOT NULL,
        note TEXT NOT NULL
      )''');
  }

  // Added in version 5: XP, badges, streak and quiz scores.
  Future<void> _createProgressTables(Database db) async {
    await db.execute('''
      CREATE TABLE progress (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        xp INTEGER NOT NULL,
        badges TEXT NOT NULL,
        streak INTEGER NOT NULL,
        lastChallengeDay TEXT
      )''');
    await db.execute('''
      CREATE TABLE quiz_scores (
        lesson TEXT PRIMARY KEY,
        score INTEGER NOT NULL
      )''');
  }

  // ---------- DML ----------
  // The "?" marks are filled from the list, which prevents SQL injection.

  // Candles

  /// Saves many candles in one batch. An existing one is replaced.
  Future<void> insertCandles(
    String symbol,
    String interval,
    List<Candle> candles,
  ) async {
    final db = await database;
    // A batch runs as one transaction and is fast for thousands of rows.
    final batch = db.batch();
    for (final c in candles) {
      batch.rawInsert(
        'INSERT OR REPLACE INTO candles '
        '(symbol, interval, openTime, open, high, low, close, volume) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        [
          symbol,
          interval,
          c.openTime.millisecondsSinceEpoch,
          c.open,
          c.high,
          c.low,
          c.close,
          c.volume,
        ],
      );
    }
    await batch.commit(noResult: true);
  }

  /// The newest [limit] candles, returned oldest first.
  Future<List<Candle>> fetchCandles(
    String symbol,
    String interval, {
    int limit = 500,
  }) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT * FROM candles WHERE symbol = ? AND interval = ? '
      'ORDER BY openTime DESC LIMIT ?',
      [symbol, interval, limit],
    );
    return rows.reversed.map(Candle.fromJson).toList();
  }

  /// Candles opening at or after [from] and before [to], oldest first.
  Future<List<Candle>> fetchCandlesBetween(
    String symbol,
    String interval,
    DateTime from,
    DateTime to,
  ) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT * FROM candles WHERE symbol = ? AND interval = ? '
      'AND openTime >= ? AND openTime < ? ORDER BY openTime',
      [
        symbol,
        interval,
        from.millisecondsSinceEpoch,
        to.millisecondsSinceEpoch,
      ],
    );
    return rows.map(Candle.fromJson).toList();
  }

  Future<int> updateCandle(String symbol, String interval, Candle c) async {
    final db = await database;
    return db.rawUpdate(
      'UPDATE candles SET open = ?, high = ?, low = ?, close = ?, volume = ? '
      'WHERE symbol = ? AND interval = ? AND openTime = ?',
      [
        c.open,
        c.high,
        c.low,
        c.close,
        c.volume,
        symbol,
        interval,
        c.openTime.millisecondsSinceEpoch,
      ],
    );
  }

  Future<int> deleteCandles(String symbol, String interval) async {
    final db = await database;
    return db.rawDelete(
      'DELETE FROM candles WHERE symbol = ? AND interval = ?',
      [symbol, interval],
    );
  }

  // Tickers (cached watchlist prices)

  Future<void> insertTicker(Ticker t) async {
    final db = await database;
    await db.rawInsert(
      'INSERT OR REPLACE INTO tickers '
      '(symbol, price, changePercent, high, low, volume) '
      'VALUES (?, ?, ?, ?, ?, ?)',
      [t.symbol, t.price, t.changePercent, t.high, t.low, t.volume],
    );
  }

  Future<List<Ticker>> fetchTickers() async {
    final db = await database;
    final rows = await db.rawQuery('SELECT * FROM tickers');
    return rows.map(Ticker.fromMap).toList();
  }

  Future<int> updateTicker(Ticker t) async {
    final db = await database;
    return db.rawUpdate(
      'UPDATE tickers SET price = ?, changePercent = ?, high = ?, low = ?, '
      'volume = ? WHERE symbol = ?',
      [t.price, t.changePercent, t.high, t.low, t.volume, t.symbol],
    );
  }

  Future<int> deleteTicker(String symbol) async {
    final db = await database;
    return db.rawDelete('DELETE FROM tickers WHERE symbol = ?', [symbol]);
  }

  // Wallet (one row, id 1)

  Future<void> insertWallet(Wallet wallet) async {
    final db = await database;
    await db.rawInsert(
      'INSERT OR REPLACE INTO wallet (id, balance) VALUES (1, ?)',
      [wallet.balance],
    );
  }

  /// Null only if the wallet row has been deleted.
  Future<Wallet?> fetchWallet() async {
    final db = await database;
    final rows = await db.rawQuery('SELECT * FROM wallet WHERE id = 1');
    return rows.isEmpty ? null : Wallet.fromJson(rows.first);
  }

  Future<int> updateWallet(Wallet wallet) async {
    final db = await database;
    return db.rawUpdate('UPDATE wallet SET balance = ? WHERE id = 1', [
      wallet.balance,
    ]);
  }

  Future<int> deleteWallet() async {
    final db = await database;
    return db.rawDelete('DELETE FROM wallet');
  }

  // Orders

  /// Returns the id SQLite gave the new row.
  Future<int> insertOrder(Order o) async => _insertOrder(await database, o);

  // A DatabaseExecutor is either the database or a transaction.
  Future<int> _insertOrder(DatabaseExecutor db, Order o) {
    return db.rawInsert(
      'INSERT INTO orders '
      '(symbol, side, type, quantity, price, createdAt, status) '
      'VALUES (?, ?, ?, ?, ?, ?, ?)',
      [
        o.symbol,
        o.side.name,
        o.type.name,
        o.quantity,
        o.price,
        o.createdAt.millisecondsSinceEpoch,
        o.status.name,
      ],
    );
  }

  /// Newest first.
  Future<List<Order>> fetchOrders() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT * FROM orders ORDER BY createdAt DESC',
    );
    return rows.map(Order.fromJson).toList();
  }

  Future<int> updateOrder(Order o) async => _updateOrder(await database, o);

  Future<int> _updateOrder(DatabaseExecutor db, Order o) {
    return db.rawUpdate(
      'UPDATE orders SET symbol = ?, side = ?, type = ?, quantity = ?, '
      'price = ?, createdAt = ?, status = ? WHERE id = ?',
      [
        o.symbol,
        o.side.name,
        o.type.name,
        o.quantity,
        o.price,
        o.createdAt.millisecondsSinceEpoch,
        o.status.name,
        o.id,
      ],
    );
  }

  Future<int> deleteOrder(int id) async {
    final db = await database;
    return db.rawDelete('DELETE FROM orders WHERE id = ?', [id]);
  }

  /// Saves an order with its effect on the wallet and position.
  /// A transaction saves all of them or none, so they cannot get out of step.
  Future<void> saveTrade(
    Order order, {
    Wallet? wallet,
    Position? position,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      if (order.id == null) {
        await _insertOrder(txn, order);
      } else {
        await _updateOrder(txn, order); // a pending order that has filled
      }
      if (wallet != null) {
        await txn.rawUpdate('UPDATE wallet SET balance = ? WHERE id = 1', [
          wallet.balance,
        ]);
      }
      if (position == null) return;
      if (position.quantity == 0) {
        await txn.rawDelete('DELETE FROM positions WHERE symbol = ?', [
          position.symbol,
        ]);
      } else {
        await _insertPosition(txn, position);
      }
    });
  }

  // Positions (one per coin)

  Future<void> insertPosition(Position p) async =>
      _insertPosition(await database, p);

  Future<void> _insertPosition(DatabaseExecutor db, Position p) async {
    await db.rawInsert(
      'INSERT OR REPLACE INTO positions '
      '(symbol, quantity, averagePrice, stopLoss, takeProfit) '
      'VALUES (?, ?, ?, ?, ?)',
      [p.symbol, p.quantity, p.averagePrice, p.stopLoss, p.takeProfit],
    );
  }

  Future<List<Position>> fetchPositions() async {
    final db = await database;
    final rows = await db.rawQuery('SELECT * FROM positions ORDER BY symbol');
    return rows.map(Position.fromJson).toList();
  }

  Future<int> updatePosition(Position p) async {
    final db = await database;
    return db.rawUpdate(
      'UPDATE positions SET quantity = ?, averagePrice = ?, stopLoss = ?, '
      'takeProfit = ? WHERE symbol = ?',
      [p.quantity, p.averagePrice, p.stopLoss, p.takeProfit, p.symbol],
    );
  }

  Future<int> deletePosition(String symbol) async {
    final db = await database;
    return db.rawDelete('DELETE FROM positions WHERE symbol = ?', [symbol]);
  }

  // Strategies

  Future<int> insertStrategy(StrategyConfig s) async {
    final db = await database;
    final row = s.toJson();
    return db.rawInsert(
      'INSERT INTO strategies (name, type, params, createdAt) '
      'VALUES (?, ?, ?, ?)',
      [row['name'], row['type'], row['params'], row['createdAt']],
    );
  }

  Future<List<StrategyConfig>> fetchStrategies() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT * FROM strategies ORDER BY createdAt DESC',
    );
    return rows.map(StrategyConfig.fromJson).toList();
  }

  Future<int> updateStrategy(StrategyConfig s) async {
    final db = await database;
    final row = s.toJson();
    return db.rawUpdate(
      'UPDATE strategies SET name = ?, type = ?, params = ? WHERE id = ?',
      [row['name'], row['type'], row['params'], s.id],
    );
  }

  Future<int> deleteStrategy(int id) async {
    final db = await database;
    return db.rawDelete('DELETE FROM strategies WHERE id = ?', [id]);
  }

  // Alerts

  Future<int> insertAlert(Alert a) async {
    final db = await database;
    final row = a.toJson();
    return db.rawInsert(
      'INSERT INTO alerts (symbol, targetPrice, isAbove, isActive, createdAt) '
      'VALUES (?, ?, ?, ?, ?)',
      [
        row['symbol'],
        row['targetPrice'],
        row['isAbove'],
        row['isActive'],
        row['createdAt'],
      ],
    );
  }

  Future<List<Alert>> fetchAlerts() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT * FROM alerts ORDER BY createdAt DESC',
    );
    return rows.map(Alert.fromJson).toList();
  }

  Future<int> updateAlert(Alert a) async {
    final db = await database;
    final row = a.toJson();
    return db.rawUpdate(
      'UPDATE alerts SET symbol = ?, targetPrice = ?, isAbove = ?, '
      'isActive = ? WHERE id = ?',
      [
        row['symbol'],
        row['targetPrice'],
        row['isAbove'],
        row['isActive'],
        a.id,
      ],
    );
  }

  Future<int> deleteAlert(int id) async {
    final db = await database;
    return db.rawDelete('DELETE FROM alerts WHERE id = ?', [id]);
  }

  // Account: used when someone logs in

  Future<String?> fetchOwner() async {
    final db = await database;
    final rows = await db.rawQuery('SELECT ownerUid FROM account WHERE id = 1');
    return rows.isEmpty ? null : rows.first['ownerUid'] as String;
  }

  Future<void> saveOwner(String uid) async {
    final db = await database;
    await db.rawInsert(
      'INSERT OR REPLACE INTO account (id, ownerUid) VALUES (1, ?)',
      [uid],
    );
  }

  /// Removes everything that belongs to the previous user. Cached market data
  /// stays, because it is the same for everyone.
  Future<void> clearUserData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.rawDelete('DELETE FROM orders');
      await txn.rawDelete('DELETE FROM positions');
      await txn.rawDelete('DELETE FROM strategies');
      await txn.rawDelete('DELETE FROM alerts');
      await txn.rawDelete('DELETE FROM favourites');
      await txn.rawDelete('DELETE FROM journal');
      await txn.rawDelete('DELETE FROM progress');
      await txn.rawDelete('DELETE FROM quiz_scores');
      await txn.rawDelete('DELETE FROM account');
      await txn.rawUpdate('UPDATE wallet SET balance = ? WHERE id = 1', [
        Wallet.startingBalance,
      ]);
    });
  }

  /// "Reset wallet": no positions, no orders, the starting balance again.
  Future<void> resetPortfolio() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.rawDelete('DELETE FROM journal');
      await txn.rawDelete('DELETE FROM orders');
      await txn.rawDelete('DELETE FROM positions');
      await txn.rawUpdate('UPDATE wallet SET balance = ? WHERE id = 1', [
        Wallet.startingBalance,
      ]);
    });
  }

  /// Replaces the wallet and positions with the copy from the cloud.
  Future<void> replacePortfolio(Wallet wallet, List<Position> positions) async {
    String describe(Wallet w, List<Position> list) =>
        '${w.balance} ${list.map((p) => '${p.toJson()}').toList()..sort()}';
    final before = describe(
      await fetchWallet() ?? Wallet(),
      await fetchPositions(),
    );
    final changed = describe(wallet, positions) != before;

    final db = await database;
    await db.transaction((txn) async {
      // Waiting orders were checked against the old numbers, so cancel them.
      if (changed) {
        await txn.rawUpdate('UPDATE orders SET status = ? WHERE status = ?', [
          OrderStatus.cancelled.name,
          OrderStatus.pending.name,
        ]);
      }
      await txn.rawInsert(
        'INSERT OR REPLACE INTO wallet (id, balance) VALUES (1, ?)',
        [wallet.balance],
      );
      await txn.rawDelete('DELETE FROM positions');
      for (final p in positions) {
        await _insertPosition(txn, p);
      }
    });
  }

  Future<void> replaceStrategies(List<StrategyConfig> strategies) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.rawDelete('DELETE FROM strategies');
      for (final s in strategies) {
        final row = s.toJson();
        await txn.rawInsert(
          'INSERT INTO strategies (name, type, params, createdAt) '
          'VALUES (?, ?, ?, ?)',
          [row['name'], row['type'], row['params'], row['createdAt']],
        );
      }
    });
  }

  Future<void> replaceAlerts(List<Alert> alerts) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.rawDelete('DELETE FROM alerts');
      for (final a in alerts) {
        final row = a.toJson();
        await txn.rawInsert(
          'INSERT INTO alerts '
          '(symbol, targetPrice, isAbove, isActive, createdAt) '
          'VALUES (?, ?, ?, ?, ?)',
          [
            row['symbol'],
            row['targetPrice'],
            row['isAbove'],
            row['isActive'],
            row['createdAt'],
          ],
        );
      }
    });
  }

  // Favourites

  Future<Set<String>> fetchFavourites() async {
    final db = await database;
    final rows = await db.rawQuery('SELECT symbol FROM favourites');
    return {for (final row in rows) row['symbol'] as String};
  }

  Future<void> insertFavourite(String symbol) async {
    final db = await database;
    await db.rawInsert(
      'INSERT OR REPLACE INTO favourites (symbol) VALUES (?)',
      [symbol],
    );
  }

  Future<int> deleteFavourite(String symbol) async {
    final db = await database;
    return db.rawDelete('DELETE FROM favourites WHERE symbol = ?', [symbol]);
  }

  // Coins: every USDT pair that can be searched for.

  Future<void> replaceCoins(List<String> symbols) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.rawDelete('DELETE FROM coins');
      final batch = txn.batch();
      for (final symbol in symbols) {
        batch.rawInsert('INSERT OR REPLACE INTO coins (symbol) VALUES (?)', [
          symbol,
        ]);
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<String>> fetchCoins() async {
    final db = await database;
    final rows = await db.rawQuery('SELECT symbol FROM coins ORDER BY symbol');
    return [for (final row in rows) row['symbol'] as String];
  }

  // Journal: at most one entry per order.

  Future<void> saveJournalEntry(JournalEntry e) async {
    final db = await database;
    await db.rawInsert(
      'INSERT OR REPLACE INTO journal (orderId, mood, note) VALUES (?, ?, ?)',
      [e.orderId, e.mood.name, e.note],
    );
  }

  Future<List<JournalEntry>> fetchJournal() async {
    final db = await database;
    final rows = await db.rawQuery('SELECT * FROM journal');
    return rows.map(JournalEntry.fromJson).toList();
  }

  Future<int> deleteJournalEntry(int orderId) async {
    final db = await database;
    return db.rawDelete('DELETE FROM journal WHERE orderId = ?', [orderId]);
  }

  // Progress: one row, plus one row per quiz taken.

  Future<Progress> fetchProgress() async {
    final db = await database;
    final rows = await db.rawQuery('SELECT * FROM progress WHERE id = 1');
    final scores = await db.rawQuery('SELECT * FROM quiz_scores');
    final row = rows.firstOrNull ?? const <String, Object?>{};
    // The badges are kept as one text: "firstTrade,scholar".
    return Progress.fromJson({
      ...row,
      'badges': (row['badges'] as String?)?.split(','),
      'quizScores': {for (final s in scores) s['lesson']: s['score']},
    });
  }

  Future<void> saveProgress(Progress progress) async {
    final db = await database;
    final json = progress.toJson();
    await db.transaction((txn) async {
      await txn.rawInsert(
        'INSERT OR REPLACE INTO progress '
        '(id, xp, badges, streak, lastChallengeDay) VALUES (1, ?, ?, ?, ?)',
        [
          progress.xp,
          progress.badges.map((b) => b.name).join(','),
          progress.streak,
          json['lastChallengeDay'],
        ],
      );
      await txn.rawDelete('DELETE FROM quiz_scores');
      for (final entry in progress.quizScores.entries) {
        await txn.rawInsert(
          'INSERT INTO quiz_scores (lesson, score) VALUES (?, ?)',
          [entry.key, entry.value],
        );
      }
    });
  }
}
