import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../l10n/translations.dart';
import '../../models/candle.dart';
import 'formatters.dart';

/// Candlestick chart. One finger: see the values of one candle.
/// Two fingers: pinch to zoom and slide through time.
class PriceChart extends StatefulWidget {
  const PriceChart({super.key, required this.candles});

  final List<Candle> candles; // oldest first

  @override
  State<PriceChart> createState() => _PriceChartState();
}

class _PriceChartState extends State<PriceChart> {
  static const _fewest = 10; // most zoomed in
  static const _axisWidth = 82.0; // space for the prices on the right

  int _count = 40; // how many candles are shown
  int _hidden = 0; // how many newer candles are off the right edge
  int? _selected; // index, among the shown candles, under the finger

  // Values when the current gesture started.
  int _startCount = 0;
  int _startHidden = 0;
  double _startX = 0;

  List<Candle> get _shown {
    final all = widget.candles;
    final count = _count.clamp(0, all.length);
    final end = all.length - _hidden.clamp(0, all.length - count);
    return all.sublist(end - count, end);
  }

  /// Which shown candle is at horizontal position [x].
  void _select(double x, double plotWidth) {
    final length = _shown.length;
    setState(() {
      _selected = (x / plotWidth * length).floor().clamp(0, length - 1);
    });
  }

  void _onScaleStart(ScaleStartDetails details) {
    _startCount = _shown.length;
    _startHidden = _hidden;
    _startX = details.localFocalPoint.dx;
  }

  void _onScaleUpdate(ScaleUpdateDetails details, double plotWidth) {
    if (details.pointerCount < 2) {
      _select(details.localFocalPoint.dx, plotWidth);
      return;
    }
    final total = widget.candles.length;
    final fewest = total < _fewest ? total : _fewest;
    setState(() {
      _selected = null;
      // Fingers moving apart (scale > 1) shows fewer, larger candles.
      _count = (_startCount / details.scale).round().clamp(fewest, total);
      // Sliding both fingers right brings older candles into view.
      final moved = details.localFocalPoint.dx - _startX;
      _hidden = (_startHidden + moved / plotWidth * _count).round().clamp(
        0,
        total - _count,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    final selected = _selected != null && _selected! < shown.length
        ? _selected
        : null;

    return Directionality(
      // Time runs left to right on a chart, in Urdu too.
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final plotWidth = constraints.maxWidth - _axisWidth;
          final last = shown.last;
          // The drawing means nothing to a screen reader, so describe it.
          return Semantics(
            label:
                'Price chart of ${shown.length} candles. '
                'Latest price ${formatPrice(last.close)}. '
                '${last.close >= shown.first.open ? 'Up' : 'Down'} '
                'from ${formatPrice(shown.first.open)}.',
            child: GestureDetector(
              onTapUp: (d) => _select(d.localPosition.dx, plotWidth),
              onScaleStart: _onScaleStart,
              onScaleUpdate: (d) => _onScaleUpdate(d, plotWidth),
              behavior: HitTestBehavior.opaque,
              // Stack draws the crosshair and tooltip on top of the chart.
              child: Stack(
                children: [
                  // The chart only draws; the GestureDetector handles touches.
                  Positioned.fill(child: IgnorePointer(child: _chart(shown))),
                  if (selected != null) ...[
                    Positioned(
                      left: (selected + 0.5) / shown.length * plotWidth,
                      top: 0,
                      bottom: 0,
                      child: Container(
                        width: 1,
                        color: context.colors.secondary,
                      ),
                    ),
                    // The tooltip sits on the side away from the finger.
                    Positioned(
                      top: 0,
                      left: selected < shown.length / 2 ? null : 0,
                      right: selected < shown.length / 2 ? _axisWidth : null,
                      child: _Tooltip(candle: shown[selected]),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _chart(List<Candle> shown) {
    var low = shown.first.low;
    var high = shown.first.high;
    for (final candle in shown) {
      if (candle.low < low) low = candle.low;
      if (candle.high > high) high = candle.high;
    }
    final margin = high > low ? (high - low) * 0.05 : high * 0.01;
    const noTitles = AxisTitles(sideTitles: SideTitles(showTitles: false));

    return CandlestickChart(
      CandlestickChartData(
        candlestickSpots: [
          for (var i = 0; i < shown.length; i++)
            CandlestickSpot(
              x: i.toDouble(),
              open: shown[i].open,
              high: shown[i].high,
              low: shown[i].low,
              close: shown[i].close,
            ),
        ],
        // Half a candle of space at each end.
        minX: -0.5,
        maxX: shown.length - 0.5,
        minY: low - margin,
        maxY: high + margin,
        candlestickPainter: DefaultCandlestickPainter(
          candlestickStyleProvider: (spot, index) {
            final color = spot.isUp
                ? context.colors.primary
                : context.colors.error;
            return CandlestickStyle(
              lineColor: color,
              lineWidth: 1,
              bodyStrokeColor: color,
              bodyStrokeWidth: 0,
              bodyFillColor: color,
              bodyWidth: 200 / shown.length, // thicker when zoomed in
              bodyRadius: 1,
            );
          },
        ),
        candlestickTouchData: CandlestickTouchData(enabled: false),
        gridData: const FlGridData(drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: noTitles,
          bottomTitles: noTitles,
          leftTitles: noTitles,
          rightTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: _axisWidth,
              getTitlesWidget: (value, meta) {
                // The very ends would overlap their neighbours.
                if (value == meta.min || value == meta.max) {
                  return const SizedBox.shrink();
                }
                return Text(
                  ' ${formatPrice(value)}',
                  style: TextStyle(
                    fontSize: 13,
                    color: context.colors.onSurfaceVariant,
                  ),
                );
              },
            ),
          ),
        ),
      ),
      duration: Duration.zero, // live updates should not animate
    );
  }
}

/// The values of the selected candle.
class _Tooltip extends StatelessWidget {
  const _Tooltip({required this.candle});

  final Candle candle;

  @override
  Widget build(BuildContext context) {
    final time = candle.openTime;
    final minutes = time.minute.toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.colors.secondary),
      ),
      child: Text(
        '${time.day}/${time.month} ${time.hour}:$minutes\n'
        '${context.tr('Price')} ${formatPrice(candle.close)}\n'
        '${context.tr('Open')} ${formatPrice(candle.open)}\n'
        '${context.tr('High')} ${formatPrice(candle.high)}\n'
        '${context.tr('Low')} ${formatPrice(candle.low)}',
        style: const TextStyle(fontSize: 11),
      ),
    );
  }
}
