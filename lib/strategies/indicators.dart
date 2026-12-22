/// The indicator maths shared by the strategies and the charts.
/// Every list has one entry per input value; null means "not enough data yet".
library;

import 'dart:math';

import 'strategy.dart';

/// Simple Moving Average: the plain average of the last [length] values.
List<double?> sma(List<double> values, int length) {
  final result = List<double?>.filled(values.length, null);
  for (var i = length - 1; i < values.length; i++) {
    var sum = 0.0;
    for (var j = i - length + 1; j <= i; j++) {
      sum += values[j];
    }
    result[i] = sum / length;
  }
  return result;
}

/// Exponential Moving Average: like the SMA, but newer values weigh more.
/// The first one is a simple average, to have somewhere to start from.
List<double?> ema(List<double> values, int length) {
  final result = List<double?>.filled(values.length, null);
  if (values.length < length) return result;
  var average = values.take(length).reduce((a, b) => a + b) / length;
  result[length - 1] = average;
  final weight = 2 / (length + 1);
  for (var i = length; i < values.length; i++) {
    average += (values[i] - average) * weight;
    result[i] = average;
  }
  return result;
}

/// How spread out the last [length] values are around their average.
List<double?> standardDeviation(List<double> values, int length) {
  final averages = sma(values, length);
  return [
    for (var i = 0; i < values.length; i++)
      if (averages[i] == null)
        null
      else
        sqrt(
          values
                  .sublist(i - length + 1, i + 1)
                  .map((v) => (v - averages[i]!) * (v - averages[i]!))
                  .reduce((a, b) => a + b) /
              length,
        ),
  ];
}

/// Buy when [fast] crosses above [slow], sell when it crosses below.
List<Signal> crossSignals(List<double?> fast, List<double?> slow) {
  final result = List.filled(fast.length, Signal.hold);
  for (var i = 1; i < fast.length; i++) {
    final fastBefore = fast[i - 1], slowBefore = slow[i - 1];
    final fastNow = fast[i], slowNow = slow[i];
    if (fastBefore == null ||
        slowBefore == null ||
        fastNow == null ||
        slowNow == null) {
      continue;
    }
    if (fastBefore <= slowBefore && fastNow > slowNow) {
      result[i] = Signal.buy; // crossed upwards
    } else if (fastBefore >= slowBefore && fastNow < slowNow) {
      result[i] = Signal.sell; // crossed downwards
    }
  }
  return result;
}
