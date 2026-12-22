import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../l10n/translations.dart';
import '../../app/theme.dart';
import '../../models/backtest_result.dart';
import 'chart_parts.dart';
import 'formatters.dart';

/// The closing price with a marker where the strategy bought and sold, its
/// indicator lines on top, and a panel below for RSI or MACD.
class SignalChart extends StatelessWidget {
  const SignalChart({super.key, required this.result});

  final BacktestResult result;

  static const _maxPoints = 400;

  @override
  Widget build(BuildContext context) {
    // Which candle each trade time belongs to.
    final index = {
      for (var i = 0; i < result.times.length; i++) result.times[i]: i,
    };
    final buys = {for (final t in result.strategy.trades) index[t.entryTime]!};
    final sells = {for (final t in result.strategy.trades) index[t.exitTime]!};
    // The trade candles are always kept, so that no marker goes missing.
    final points = sampled(result.closes.length, _maxPoints, {
      ...buys,
      ...sells,
    });

    LineChartBarData line(List<double?> values, Color colour, double width) {
      return LineChartBarData(
        spots: [
          for (final i in points)
            // nullSpot leaves a gap where an indicator has no value yet.
            values[i] == null
                ? FlSpot.nullSpot
                : FlSpot(i.toDouble(), values[i]!),
        ],
        color: colour,
        barWidth: width,
        dotData: const FlDotData(show: false),
      );
    }

    // Dots only, no line between them.
    LineChartBarData markers(Set<int> at, Color colour) {
      return LineChartBarData(
        spots: [
          for (final i in at.toList()..sort())
            FlSpot(i.toDouble(), result.closes[i]),
        ],
        color: colour,
        barWidth: 0,
        dotData: FlDotData(
          getDotPainter: (spot, percent, bar, i) => FlDotCirclePainter(
            radius: 3,
            color: colour,
            strokeColor: context.colors.onSurface,
            strokeWidth: 0.5,
          ),
        ),
      );
    }

    LineChart chart(List<LineChartBarData> lines) {
      // Room above and below, so markers at the extremes are not cut off.
      final values = [
        for (final bar in lines)
          for (final spot in bar.spots)
            if (spot.isNotNull()) spot.y,
      ];
      final low = values.isEmpty ? 0.0 : values.reduce(min);
      final high = values.isEmpty ? 1.0 : values.reduce(max);
      final room = high == low ? 1.0 : (high - low) * 0.04;
      return LineChart(
        // Pinch to zoom in sideways, then drag.
        transformationConfig: const FlTransformationConfig(
          scaleAxis: FlScaleAxis.horizontal,
          maxScale: 10,
        ),
        LineChartData(
          minY: low - room,
          maxY: high + room,
          minX: 0,
          maxX: (result.closes.length - 1).toDouble(),
          clipData: const FlClipData.all(),
          lineBarsData: lines,
          gridData: const FlGridData(drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          lineTouchData: const LineTouchData(enabled: false),
          titlesData: leftTitles(context, _axisLabel),
        ),
      );
    }

    Color colour(int i) => extraLineColours[i % extraLineColours.length];
    final overlays = result.priceLines.entries.toList();
    final panel = result.panelLines.entries.toList();

    return Directionality(
      // Time runs left to right on a chart, in Urdu too.
      textDirection: TextDirection.ltr,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            ChartLegend({
              context.tr('Price'): context.colors.onSurfaceVariant,
              context.tr('Buy'): context.colors.primary,
              context.tr('Sell'): context.colors.error,
              for (var i = 0; i < overlays.length; i++)
                overlays[i].key: colour(i),
            }),
            const SizedBox(height: 8),
            Expanded(
              flex: 3,
              child: Semantics(
                label: context.tr('Price chart with {0} buys and {1} sells.', [
                  buys.length,
                  sells.length,
                ]),
                child: chart([
                  line(result.closes, context.colors.onSurfaceVariant, 1.5),
                  for (var i = 0; i < overlays.length; i++)
                    line(overlays[i].value, colour(i), 1.5),
                  markers(buys, context.colors.primary),
                  markers(sells, context.colors.error),
                ]),
              ),
            ),
            if (panel.isNotEmpty) ...[
              const SizedBox(height: 8),
              ChartLegend({
                for (var i = 0; i < panel.length; i++) panel[i].key: colour(i),
              }),
              Expanded(
                child: chart([
                  for (var i = 0; i < panel.length; i++)
                    line(panel[i].value, colour(i), 1.5),
                ]),
              ),
            ],
            ChartDates(result.times),
          ],
        ),
      ),
    );
  }

  String _axisLabel(double value) {
    if (value.abs() >= 1000) return formatMoney(value).split('.').first;
    if (value.abs() >= 1) return value.toStringAsFixed(1);
    return value.toStringAsPrecision(3);
  }
}
