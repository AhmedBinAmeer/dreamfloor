import '../../models/backtest_result.dart';

/// The trades and the equity curve as CSV text, which spreadsheets can open.
String backtestCsv(BacktestResult result) {
  final lines = [
    'Trades',
    'bought,buy price,sold,sell price,profit USDT,profit %',
    for (final t in result.strategy.trades)
      [
        t.entryTime.toIso8601String(),
        t.entryPrice,
        t.exitTime.toIso8601String(),
        t.exitPrice,
        t.profit.toStringAsFixed(2),
        t.profitPercent.toStringAsFixed(2),
      ].join(','),
    '',
    'Account value',
    [
      'time',
      _cell(result.name),
      'Buy and hold',
      ...result.comparisons.keys.map(_cell),
    ].join(','),
    for (var i = 0; i < result.times.length; i++)
      [
        result.times[i].toIso8601String(),
        result.strategy.equity[i].toStringAsFixed(2),
        result.buyAndHold.equity[i].toStringAsFixed(2),
        for (final run in result.comparisons.values)
          run.equity[i].toStringAsFixed(2),
      ].join(','),
  ];
  return '${lines.join('\n')}\n';
}

/// A name may contain commas or quotes, so wrap it in quotes. A leading
/// = + - or @ would be read by a spreadsheet as a formula.
String _cell(String text) {
  final safe = text.startsWith(RegExp(r'[=+\-@]')) ? "'$text" : text;
  return '"${safe.replaceAll('"', '""')}"';
}
