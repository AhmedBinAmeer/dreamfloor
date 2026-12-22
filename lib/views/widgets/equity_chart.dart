import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../models/backtest_result.dart';
import 'formatters.dart';

/// Account value over time: the strategy against buy-and-hold.
class EquityChart extends StatelessWidget {
  const EquityChart({super.key, required this.result});

  final BacktestResult result;

  static const _maxPoints = 300; // more than this cannot be seen on a phone

  /// Every n-th value (and always the last), so drawing stays fast.
  List<FlSpot> _spots(List<double> values) {
    final step = (values.length / _maxPoints).ceil();
    return [
      for (var i = 0; i < values.length - 1; i += step)
        FlSpot(i.toDouble(), values[i]),
      FlSpot((values.length - 1).toDouble(), values.last),
    ];
  }

  LineChartBarData _line(List<double> values, Color colour) {
    return LineChartBarData(
      spots: _spots(values),
      color: colour,
      barWidth: 2,
      dotData: const FlDotData(show: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    const noTitles = AxisTitles(sideTitles: SideTitles(showTitles: false));

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legend('Strategy', context.colors.primary),
              const SizedBox(width: 24),
              _legend('Buy and hold', context.colors.secondary),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Semantics(
              label:
                  'Equity chart. Strategy ends at '
                  '${formatMoney(result.strategy.equity.last)}, buy and hold at '
                  '${formatMoney(result.buyAndHold.equity.last)} USDT.',
              child: LineChart(
                LineChartData(
                  lineBarsData: [
                    _line(result.strategy.equity, context.colors.primary),
                    _line(result.buyAndHold.equity, context.colors.secondary),
                  ],
                  gridData: const FlGridData(drawVerticalLine: false),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (_) =>
                          context.colors.surfaceContainerHigh,
                      getTooltipItems: (spots) => [
                        for (final spot in spots)
                          LineTooltipItem(
                            formatMoney(spot.y),
                            TextStyle(color: spot.bar.color),
                          ),
                      ],
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: noTitles,
                    bottomTitles: noTitles,
                    rightTitles: noTitles,
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 60,
                        getTitlesWidget: (value, meta) {
                          if (value == meta.min || value == meta.max) {
                            return const SizedBox.shrink();
                          }
                          return Text(
                            formatMoney(value).split('.').first,
                            style: TextStyle(
                              fontSize: 11,
                              color: context.colors.onSurfaceVariant,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(formatDate(result.times.first)),
              Text(formatDate(result.times.last)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legend(String text, Color colour) {
    return Row(
      children: [
        Container(width: 12, height: 12, color: colour),
        const SizedBox(width: 6),
        Text(text),
      ],
    );
  }
}
