import '../../models/backtest_result.dart';
import 'formatters.dart';

/// The text that the Share button sends.
String backtestSummary(BacktestResult result) {
  final run = result.strategy;
  return [
    'Dreamfloor backtest: ${result.title}',
    '${formatDate(result.times.first)} to ${formatDate(result.times.last)}',
    'Start balance: ${formatMoney(result.startBalance)}',
    'Final balance: ${formatMoney(run.equity.last)}',
    'Total return: ${formatPercent(run.totalReturn)}',
    'Buy and hold: ${formatPercent(result.buyAndHold.totalReturn)}',
    'Max drawdown: ${run.maxDrawdown.toStringAsFixed(2)}%',
    'Win rate: ${run.winRate.toStringAsFixed(1)}% '
        'of ${run.trades.length} trades',
    'Virtual money only. Not financial advice.',
  ].join('\n');
}
