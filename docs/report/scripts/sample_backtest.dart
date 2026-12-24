// Runs the app's BacktestEngine on 500 BTCUSDT 1h candles with an SMA 10/30
// crossover and prints the metrics and the first 10 trades.
//
//   dart run docs/report/scripts/sample_backtest.dart
//
// The candles are in docs/report/data/btcusdt_1h.json: the same Binance
// klines request the app makes (GET /api/v3/klines?symbol=BTCUSDT&
// interval=1h&limit=500), saved so the run can be repeated.
// A command-line tool: printing to the terminal is its job.
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';

import 'package:dreamfloor/adapters/binance_candle_adapter.dart';
import 'package:dreamfloor/engine/backtest_engine.dart';
import 'package:dreamfloor/strategies/sma_crossover.dart';

String money(double v) => v.toStringAsFixed(2);
String time(DateTime t) =>
    t.toUtc().toIso8601String().substring(0, 16).replaceFirst('T', ' ');

void main() {
  final rows = jsonDecode(
    File('docs/report/data/btcusdt_1h.json').readAsStringSync(),
  ) as List<dynamic>;
  // The Adapter pattern: Binance's arrays become the app's Candle objects.
  final adapter = BinanceCandleAdapter();
  final candles = [for (final row in rows) adapter.adapt(row as List)];

  final result = BacktestEngine().run(
    BacktestRequest(
      candles: candles,
      strategy: SmaCrossoverStrategy(fast: 10, slow: 30),
      startBalance: 10000,
    ),
  );
  final run = result.strategy;
  final hold = result.buyAndHold;

  print(
    'Data: BTCUSDT 1h, ${candles.length} candles, '
    '${time(candles.first.openTime)} to ${time(candles.last.openTime)} UTC',
  );
  print('Strategy: SMA crossover, fast 10, slow 30');
  print('Start balance: 10,000 USDT, fee 0.1% per trade');
  print('Signals are traded at the NEXT candle\'s open (no look-ahead).');
  print('');
  print('Metrics');
  print('  Total return       ${money(run.totalReturn)} %');
  print('  Buy and hold       ${money(hold.totalReturn)} %');
  print(
    '  Versus buy & hold  ${money(run.totalReturn - hold.totalReturn)} points',
  );
  print('  Max drawdown       ${money(run.maxDrawdown)} %');
  print('  Trades             ${run.trades.length}');
  print('  Win rate           ${money(run.winRate)} %');
  print('  Average win        ${money(run.averageWin)} USDT');
  print('  Average loss       ${money(run.averageLoss)} USDT');
  final factor = run.profitFactor;
  print(
    '  Profit factor      ${factor == null ? '- (no losing trades)' : factor.toStringAsFixed(2)}',
  );
  print(
    '  Sharpe ratio       ${run.sharpe.toStringAsFixed(2)} (yearly, risk-free rate 0)',
  );
  print('  End balance        ${money(run.equity.last)} USDT');
  print('');
  print('First 10 trades');
  print(
    '  #   Entry (UTC)        Entry price   Exit (UTC)         Exit price    Profit USDT   Profit %',
  );
  for (var i = 0; i < run.trades.length && i < 10; i++) {
    final t = run.trades[i];
    print(
      '  ${(i + 1).toString().padRight(3)} ${time(t.entryTime)}  '
      '${money(t.entryPrice).padLeft(11)}   ${time(t.exitTime)}  '
      '${money(t.exitPrice).padLeft(11)}   ${money(t.profit).padLeft(11)}   '
      '${money(t.profitPercent).padLeft(8)}',
    );
  }
}
