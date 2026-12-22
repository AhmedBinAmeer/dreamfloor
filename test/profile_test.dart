import 'dart:io';
import 'dart:typed_data';

import 'package:dreamfloor/models/order.dart';
import 'package:dreamfloor/models/trading_stats.dart';
import 'package:dreamfloor/repositories/profile_repository.dart';
import 'package:dreamfloor/services/firebase_service.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeProfileCloud implements FirebaseService {
  final profile = <String, dynamic>{};

  @override
  Future<void> updateProfile(String uid, Map<String, dynamic> data) async =>
      profile.addAll(data);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('the avatar is saved as a file and as a small cloud copy', () async {
    final folder = Directory.systemTemp.createTempSync('dreamfloor_avatar');
    addTearDown(() => folder.deleteSync(recursive: true));
    final cloud = FakeProfileCloud();
    final repository = ProfileRepository(cloud, folder: () async => folder);

    await repository.saveAvatar('u1', Uint8List.fromList([1, 2, 3]));
    expect(cloud.profile['avatar'], 'AQID');
    expect(File('${folder.path}/avatar_u1.jpg').readAsBytesSync(), [1, 2, 3]);

    // 80 KB of picture is more than 100 KB of base64 text.
    await expectLater(
      repository.saveAvatar('u1', Uint8List(80 * 1024)),
      throwsA(isA<AccountException>()),
    );
    expect(cloud.profile['avatar'], 'AQID');
  });

  test('trading stats count trades and find the favourite coin', () {
    Order order(String symbol, OrderSide side) => Order(
      symbol: symbol,
      side: side,
      type: OrderType.market,
      quantity: 2,
      price: 100,
      createdAt: DateTime(2026),
      status: OrderStatus.filled,
    );
    final stats = TradingStats.from([
      order('BTCUSDT', OrderSide.buy),
      order('ETHUSDT', OrderSide.buy),
      order('ETHUSDT', OrderSide.sell),
    ]);
    expect((stats.trades, stats.buys, stats.sells), (3, 2, 1));
    expect(stats.volume, 600);
    expect(stats.favouriteSymbol, 'ETHUSDT');
  });
}
