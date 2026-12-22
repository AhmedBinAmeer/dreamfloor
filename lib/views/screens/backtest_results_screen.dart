import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../models/backtest_result.dart';
import '../../services/share_service.dart';
import '../widgets/backtest_csv.dart';
import '../widgets/equity_chart.dart';
import '../widgets/formatters.dart';
import '../widgets/signal_chart.dart';
import '../widgets/share_summary.dart';

/// The outcome of a backtest in four tabs. It only displays the result it is
/// given, so it needs no ViewModel.
class BacktestResultsScreen extends StatelessWidget {
  const BacktestResultsScreen({super.key, required this.result});

  final BacktestResult result;

  @override
  Widget build(BuildContext context) {
    // DefaultTabController keeps the TabBar and TabBarView in step.
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Results'),
          actions: [
            IconButton(
              tooltip: 'Export CSV',
              icon: const Icon(Icons.table_view),
              onPressed: () => context.read<ShareService>().shareFile(
                'dreamfloor_backtest.csv',
                backtestCsv(result),
              ),
            ),
            IconButton(
              tooltip: 'Share',
              icon: const Icon(Icons.share),
              onPressed: () => context.read<ShareService>().shareText(
                backtestSummary(result),
                subject: 'Dreamfloor backtest',
              ),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Chart'),
              Tab(text: 'Price'),
              Tab(text: 'Trades'),
              Tab(text: 'Stats'),
            ],
          ),
        ),
        body: SafeArea(
          child: TabBarView(
            children: [
              EquityChart(result: result),
              SignalChart(result: result),
              _trades(context),
              _stats(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _trades(BuildContext context) {
    final trades = result.strategy.trades;
    if (trades.isEmpty) {
      return const Center(child: Text('The strategy never traded.'));
    }
    // Two scroll views, so the table can move down and sideways.
    return SingleChildScrollView(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columnSpacing: 24,
          columns: const [
            DataColumn(label: Text('#'), numeric: true),
            DataColumn(label: Text('Result'), numeric: true),
            DataColumn(label: Text('Bought')),
            DataColumn(label: Text('Price'), numeric: true),
            DataColumn(label: Text('Sold')),
            DataColumn(label: Text('Price'), numeric: true),
          ],
          rows: [
            for (var i = 0; i < trades.length; i++)
              DataRow(
                cells: [
                  DataCell(Text('${i + 1}')),
                  DataCell(
                    Text(
                      formatPercent(trades[i].profitPercent),
                      style: TextStyle(
                        color: _colour(context, trades[i].profitPercent),
                      ),
                    ),
                  ),
                  DataCell(Text(formatDate(trades[i].entryTime))),
                  DataCell(Text(formatPrice(trades[i].entryPrice))),
                  DataCell(Text(formatDate(trades[i].exitTime))),
                  DataCell(Text(formatPrice(trades[i].exitPrice))),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _stats(BuildContext context) {
    final run = result.strategy;
    final hold = result.buyAndHold;
    final difference = run.totalReturn - hold.totalReturn;

    final factor = run.profitFactor;
    final metrics = [
        _metric(
          context,
          'Total return',
          formatPercent(run.totalReturn),
          _colour(context, run.totalReturn),
        ),
        _metric(
          context,
          'Buy and hold',
          formatPercent(hold.totalReturn),
          _colour(context, hold.totalReturn),
        ),
        _metric(
          context,
          'Vs buy and hold',
          formatPercent(difference),
          _colour(context, difference),
        ),
        _metric(context, 'Final balance', formatMoney(run.equity.last), null),
        _metric(
          context,
          'Max drawdown',
          '${run.maxDrawdown.toStringAsFixed(2)}%',
          null,
        ),
        _metric(
          context,
          'Hold drawdown',
          '${hold.maxDrawdown.toStringAsFixed(2)}%',
          null,
        ),
        _metric(
          context,
          'Win rate',
          '${run.winRate.toStringAsFixed(1)}%',
          null,
        ),
        _metric(context, 'Trades', '${run.trades.length}', null),
        _metric(context, 'Sharpe ratio', run.sharpe.toStringAsFixed(2), null),
        _metric(
          context,
          'Profit factor',
          factor == null ? 'No losses' : factor.toStringAsFixed(2),
          null,
        ),
        _metric(context, 'Average win', formatMoney(run.averageWin), null),
        _metric(context, 'Average loss', formatMoney(run.averageLoss), null),
    ];

    return CustomScrollView(
      slivers: [
        if (result.comparisons.isNotEmpty)
          SliverToBoxAdapter(child: _comparison()),
        SliverPadding(
          padding: const EdgeInsets.all(8),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 260,
              mainAxisExtent: MediaQuery.textScalerOf(context).scale(96),
            ),
            delegate: SliverChildListDelegate(metrics),
          ),
        ),
      ],
    );
  }

  /// The strategies side by side; the cards below describe the main one.
  Widget _comparison() {
    final runs = {result.name: result.strategy, ...result.comparisons};
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 24,
        columns: const [
          DataColumn(label: Text('Strategy')),
          DataColumn(label: Text('Return'), numeric: true),
          DataColumn(label: Text('Drawdown'), numeric: true),
          DataColumn(label: Text('Sharpe'), numeric: true),
          DataColumn(label: Text('Trades'), numeric: true),
        ],
        rows: [
          for (final entry in runs.entries)
            DataRow(
              cells: [
                DataCell(Text(entry.key)),
                DataCell(Text(formatPercent(entry.value.totalReturn))),
                DataCell(
                  Text('${entry.value.maxDrawdown.toStringAsFixed(2)}%'),
                ),
                DataCell(Text(entry.value.sharpe.toStringAsFixed(2))),
                DataCell(Text('${entry.value.trades.length}')),
              ],
            ),
        ],
      ),
    );
  }

  Color _colour(BuildContext context, double value) =>
      value >= 0 ? context.colors.primary : context.colors.error;

  Widget _metric(
    BuildContext context,
    String label,
    String value,
    Color? colour,
  ) {
    return Card(
      color: context.colors.surfaceContainer,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // FittedBox shrinks long text instead of wrapping it.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(color: context.colors.onSurfaceVariant),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: colour,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
