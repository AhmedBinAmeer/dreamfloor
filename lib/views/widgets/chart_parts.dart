import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../app/theme.dart';
import 'formatters.dart';

/// Pieces shared by the backtest charts.

/// Every n-th position, always the last, plus any that must be kept. A phone
/// cannot show more than a few hundred points, and drawing fewer is faster.
List<int> sampled(int length, int maxPoints, [Iterable<int> keep = const []]) {
  final step = (length / maxPoints).ceil();
  return {
    for (var i = 0; i < length - 1; i += step) i,
    length - 1,
    ...keep,
  }.toList()..sort();
}

/// Price or money labels on the left only.
FlTitlesData leftTitles(BuildContext context, String Function(double) label) {
  const none = AxisTitles(sideTitles: SideTitles(showTitles: false));
  return FlTitlesData(
    topTitles: none,
    bottomTitles: none,
    rightTitles: none,
    leftTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 60,
        getTitlesWidget: (value, meta) {
          if (value == meta.min || value == meta.max) {
            return const SizedBox.shrink();
          }
          return Text(
            label(value),
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontSize: 10,
              color: context.colors.onSurfaceVariant,
            ),
          );
        },
      ),
    ),
  );
}

/// Coloured squares with names; wraps when there are many.
class ChartLegend extends StatelessWidget {
  const ChartLegend(this.entries, {super.key});

  final Map<String, Color> entries;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 16,
      children: [
        for (final entry in entries.entries)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 12, height: 12, color: entry.value),
              const SizedBox(width: 6),
              Flexible(child: Text(entry.key)),
            ],
          ),
      ],
    );
  }
}

/// The first and last date under a chart.
class ChartDates extends StatelessWidget {
  const ChartDates(this.times, {super.key});

  final List<DateTime> times;

  @override
  Widget build(BuildContext context) {
    // A Wrap moves the second date down if both do not fit on one line.
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 8,
        children: [Text(formatDate(times.first)), Text(formatDate(times.last))],
      ),
    );
  }
}

/// Colours for extra lines, chosen to stand apart from teal and gold.
const extraLineColours = [
  Color(0xFF6C8CFF),
  Color(0xFFD67BFF),
  Color(0xFFFF9F43),
];
