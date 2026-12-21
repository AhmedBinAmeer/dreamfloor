import 'dart:io';

import 'package:dreamfloor/repositories/market_repository.dart';
import 'package:dreamfloor/services/api_client.dart';
import 'package:dreamfloor/services/database_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Replies like Binance, or fails like a phone with no internet.
class FakeApiClient implements ApiClient {
  bool fail = false;

  @override
  Future<dynamic> get(String path, Map<String, String> query) async {
    if (fail) throw ApiException('No connection');
    if (path.endsWith('klines')) {
      return [
        [1700000000000, '1', '2', '0.5', '1.5', '10'],
      ];
    }
    return {
      'symbol': query['symbol'],
      'lastPrice': '100',
      'priceChangePercent': '2',
      'highPrice': '110',
      'lowPrice': '90',
      'volume': '7',
    };
  }
}

void main() {
  late Directory folder;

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

  test('fetched data can still be read when the internet fails', () async {
    final api = FakeApiClient();
    final repository = MarketRepository(api, DatabaseHelper.instance);
    expect(await repository.cachedWatchlist(), isEmpty);

    await repository.fetchWatchlist();
    await repository.fetchCandles('BTCUSDT');
    api.fail = true;

    expect(repository.fetchWatchlist(), throwsA(isA<ApiException>()));
    final tickers = await repository.cachedWatchlist();
    expect(tickers.map((t) => t.symbol), MarketRepository.watchlist);
    expect((await repository.cachedCandles('BTCUSDT')).single.close, 1.5);
  });
}
