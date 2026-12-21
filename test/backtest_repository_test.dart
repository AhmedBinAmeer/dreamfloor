import 'dart:io';
import 'dart:math';

import 'package:dreamfloor/repositories/backtest_repository.dart';
import 'package:dreamfloor/services/api_client.dart';
import 'package:dreamfloor/services/database_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Serves one candle per hour, at most `limit` per request, like Binance.
class HourlyApi implements ApiClient {
  bool fail = false;
  int requests = 0;

  @override
  Future<dynamic> get(String path, Map<String, String> query) async {
    if (fail) throw ApiException('No connection');
    requests++;
    const hour = 3600000;
    final start = int.parse(query['startTime']!);
    final end = int.parse(query['endTime']!);
    final first = (start / hour).ceil() * hour;
    final count = min(
      int.parse(query['limit']!),
      max(0, (end - first) ~/ hour + 1),
    );
    return [
      for (var i = 0; i < count; i++)
        [first + i * hour, '1', '2', '0.5', '1.5', '10'],
    ];
  }
}

void main() {
  late Directory folder;
  const hour = Duration(hours: 1);
  final from = DateTime.utc(2026, 1, 1).toLocal();
  final to = from.add(hour * 2500);

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('dreamfloor_test');
    await databaseFactory.setDatabasesPath(folder.path);
  });

  tearDown(() async {
    await DatabaseHelper.instance.close();
    folder.deleteSync(recursive: true);
  });

  test('long ranges are downloaded in pages of 1000', () async {
    final api = HourlyApi();
    final repository = BacktestRepository(api, DatabaseHelper.instance);
    final candles = await repository.history('BTCUSDT', '1h', hour, from, to);
    expect(api.requests, 3);
    expect(candles.length, 2500);
    expect(candles.last.openTime, to.subtract(hour));
  });

  test('offline, the cache is used only if it covers the range', () async {
    final api = HourlyApi();
    final repository = BacktestRepository(api, DatabaseHelper.instance);
    await repository.history('BTCUSDT', '1h', hour, from, to);
    api.fail = true;

    final inside = await repository.history(
      'BTCUSDT',
      '1h',
      hour,
      from.add(hour * 10),
      from.add(hour * 20),
    );
    expect(inside.length, 10);
    expect(
      repository.history('BTCUSDT', '1h', hour, from, to.add(hour * 100)),
      throwsA(isA<ApiException>()),
    );
  });
}
