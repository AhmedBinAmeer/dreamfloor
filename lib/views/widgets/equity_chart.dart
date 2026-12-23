import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../l10n/translations.dart';
import '../../app/theme.dart';
import '../../models/backtest_result.dart';
import 'chart_parts.dart';
import 'formatters.dart';

/// Account value over time: the strategy against buy-and-hold.
class EquityChart extends StatelessWidget {
  const EquityChart({super.key, required this.result});

  final BacktestResult result;

  static const _maxPoints = 300; // more than this cannot be seen on a phone

  LineChartBarData _line(List<double> values, Color colour) {
    return LineChartBarData(
      spots: [
        for (final i in sampled(values.length, _maxPoints))
          FlSpot(i.toDouble(), values[i]),
      ],
      color: colour,
      barWidth: 2,
      dotData: const FlDotData(show: false),
      // A soft gradient under the line, fading to nothing at the bottom.
      belowBarData: BarAreaData(
        show: true,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colour.withValues(alpha: 0.22), colour.withValues(alpha: 0)],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // One entry per line: name -> (values, colour).
    final lines = {
      result.name: (result.strategy.equity, context.colors.primary),
      context.tr('Buy and hold'): (
        result.buyAndHold.equity,
        context.colors.secondary,
      ),
      for (final (i, other) in result.comparisons.entries.indexed)
        other.key: (other.value.equity, extraLineColours[i]),
    };

    return Directionality(
      // Time runs left to right on a chart, in Urdu too.
      textDirection: TextDirection.ltr,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            ChartLegend({
              for (final line in lines.entries) line.key: line.value.$2,
            }),
            const SizedBox(height: 12),
            Expanded(
              child: Semantics(
                label:
                    'Equity chart. ${[for (final line in lines.entries) '${line.key} ends at ${formatMoney(line.value.$1.last)}'].join(', ')} USDT.',
                child: LineChart(
                  LineChartData(
                    lineBarsData: [
                      for (final (values, colour) in lines.values)
                        _line(values, colour),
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
                    titlesData: leftTitles(
                      context,
                      (value) => formatMoney(value).split('.').first,
                    ),
                  ),
                ),
              ),
            ),
            ChartDates(result.times),
          ],
        ),
      ),
    );
  }
}
