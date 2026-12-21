import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../models/backtest_result.dart';
import '../../services/share_service.dart';
import '../widgets/equity_chart.dart';
import '../widgets/formatters.dart';
import '../widgets/share_summary.dart';

/// The outcome of a backtest in three tabs. It only displays the result it is
/// given, so it needs no ViewModel.
class BacktestResultsScreen extends StatelessWidget {
  const BacktestResultsScreen({super.key, required this.result});

  final BacktestResult result;

  @override
  Widget build(BuildContext context) {
    // DefaultTabController keeps the TabBar and TabBarView in step.
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Results'),
          actions: [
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
              Tab(text: 'Trades'),
              Tab(text: 'Stats'),
            ],
          ),
        ),
        body: SafeArea(
          child: TabBarView(
            children: [
              EquityChart(result: result),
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

    return GridView(
      padding: const EdgeInsets.all(8),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 260,
        mainAxisExtent: MediaQuery.textScalerOf(context).scale(96),
      ),
      children: [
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
      ],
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
          Text(label, style: TextStyle(color: context.colors.onSurfaceVariant)),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: colour,
            ),
          ),
        ],
      ),
    );
  }
}
