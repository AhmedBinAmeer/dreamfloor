import 'package:dreamfloor/models/ticker.dart';
import 'package:dreamfloor/services/price_socket.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_market_repository.dart';

void main() {
  test('the address asks for every symbol on one connection', () {
    final socket = PriceSocket({'BTCUSDT', 'ETHUSDT'});
    expect(
      socket.uri.toString(),
      'wss://stream.binance.com:9443/stream'
      '?streams=btcusdt@ticker/ethusdt@ticker',
    );
  });

  test('backoff doubles and stops at 30 seconds', () {
    final waits = [for (var i = 0; i < 8; i++) PriceSocket.backoff(i)];
    expect(waits.map((w) => w.inSeconds), [1, 2, 4, 8, 16, 30, 30, 30]);
  });

  // testWidgets gives a fake clock: pump() moves time forward instantly.
  testWidgets('messages become tickers on the stream', (tester) async {
    final server = FakeSocketServer();
    final socket = server.socket();
    final received = <Ticker>[];
    socket.prices.listen(received.add);
    socket.connect();

    server.send('BTCUSDT', 101.5);
    await tester.pump();
    expect(received.single.symbol, 'BTCUSDT');
    expect(received.single.price, 101.5);
    socket.disconnect();
  });

  testWidgets('a dropped connection is retried with longer waits', (
    tester,
  ) async {
    final server = FakeSocketServer();
    final socket = server.socket()..connect();

    server.drop();
    await tester.pump(const Duration(milliseconds: 900));
    expect(server.opened, 1);
    await tester.pump(const Duration(milliseconds: 200));
    expect(server.opened, 2);

    server.drop(); // fails again, so the wait is now 2 seconds
    await tester.pump(const Duration(milliseconds: 1500));
    expect(server.opened, 2);
    await tester.pump(const Duration(seconds: 1));
    expect(server.opened, 3);
    socket.disconnect();
  });

  testWidgets('a silent connection is replaced', (tester) async {
    final server = FakeSocketServer();
    final socket = server.socket()..connect();
    await tester.pump(const Duration(seconds: 17)); // 15 s silence + 1 s wait
    expect(server.opened, 2);
    socket.disconnect();
  });

  testWidgets('no retry after disconnect', (tester) async {
    final server = FakeSocketServer();
    final socket = server.socket()..connect();
    server.drop();
    await tester.pump();
    socket.disconnect();
    await tester.pump(const Duration(minutes: 1));
    expect(server.opened, 1);
  });

  testWidgets('watching another coin reconnects without a lost line', (
    tester,
  ) async {
    final server = FakeSocketServer();
    final socket = server.socket();
    final status = <bool>[];
    socket.connectionChanges.listen(status.add);
    socket.connect();

    socket.watch({...socket.symbols}); // the same coins: nothing happens
    expect(server.opened, 1);
    socket.watch({...socket.symbols, 'DOGEUSDT'});
    await tester.pump();
    expect(server.opened, 2);
    expect(socket.uri.toString(), contains('dogeusdt@ticker'));
    expect(status, isEmpty);
    socket.disconnect();
  });
}
