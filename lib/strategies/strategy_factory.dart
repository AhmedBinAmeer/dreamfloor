import 'bollinger.dart';
import 'buy_and_hold.dart';
import 'ema_crossover.dart';
import 'macd.dart';
import 'rsi.dart';
import 'sma_crossover.dart';
import 'strategy.dart';

/// One adjustable setting of a strategy: used to draw its Slider.
class ParameterSpec {
  const ParameterSpec(
    this.key,
    this.label,
    this.min,
    this.max,
    this.initial,
    this.grid,
  );

  final String key;
  final String label;
  final int min;
  final int max;
  final int initial;
  final List<int> grid; // the values the optimiser tries
}

/// Factory method pattern: callers give a type name and settings, and get the
/// right Strategy subclass without naming the class themselves.
class StrategyFactory {
  /// Type name -> name shown on screen.
  static const types = {
    'smaCrossover': 'SMA crossover',
    'emaCrossover': 'EMA crossover',
    'rsi': 'RSI',
    'macd': 'MACD',
    'bollinger': 'Bollinger bands',
    'buyAndHold': 'Buy and hold',
  };

  static const _parameters = {
    'smaCrossover': [
      ParameterSpec('fast', 'Fast period', 2, 50, 10, [5, 10, 15, 20, 30]),
      ParameterSpec('slow', 'Slow period', 5, 200, 30, [20, 30, 50, 100, 150]),
    ],
    'emaCrossover': [
      ParameterSpec('fast', 'Fast period', 2, 50, 12, [5, 9, 12, 20, 30]),
      ParameterSpec('slow', 'Slow period', 5, 200, 26, [21, 26, 50, 100, 150]),
    ],
    'rsi': [
      ParameterSpec('period', 'RSI period', 2, 30, 14, [7, 10, 14, 21]),
      ParameterSpec('oversold', 'Oversold level (buy below)', 10, 60, 30, [
        20,
        25,
        30,
        35,
      ]),
      ParameterSpec('overbought', 'Overbought level (sell above)', 40, 90, 70, [
        65,
        70,
        75,
        80,
      ]),
    ],
    'macd': [
      ParameterSpec('fast', 'Fast period', 2, 30, 12, [8, 12, 16]),
      ParameterSpec('slow', 'Slow period', 5, 60, 26, [21, 26, 35]),
      ParameterSpec('signal', 'Signal period', 2, 30, 9, [6, 9, 12]),
    ],
    'bollinger': [
      ParameterSpec('period', 'Average period', 5, 100, 20, [10, 20, 30, 50]),
      ParameterSpec('deviations', 'Band width (deviations)', 1, 4, 2, [
        1,
        2,
        3,
      ]),
    ],
    'buyAndHold': <ParameterSpec>[],
  };

  static List<ParameterSpec> parametersOf(String type) =>
      _parameters[type] ?? const [];

  static Map<String, num> defaultsOf(String type) => {
    for (final p in parametersOf(type)) p.key: p.initial,
  };

  /// Null if the settings make sense, otherwise what is wrong.
  static String? validate(String type, Map<String, num> params) {
    final p = {...defaultsOf(type), ...params};
    if (const {'smaCrossover', 'emaCrossover', 'macd'}.contains(type) &&
        p['fast']! >= p['slow']!) {
      return 'The fast period must be smaller than the slow period.';
    }
    if (type == 'rsi' && p['oversold']! >= p['overbought']!) {
      return 'Oversold must be lower than overbought.';
    }
    return null;
  }

  static Strategy create(String type, Map<String, num> params) {
    final problem = validate(type, params);
    if (problem != null) throw ArgumentError(problem);
    // Missing settings fall back to the defaults.
    final p = {...defaultsOf(type), ...params};

    switch (type) {
      case 'smaCrossover':
        return SmaCrossoverStrategy(
          fast: p['fast']!.toInt(),
          slow: p['slow']!.toInt(),
        );
      case 'emaCrossover':
        return EmaCrossoverStrategy(
          fast: p['fast']!.toInt(),
          slow: p['slow']!.toInt(),
        );
      case 'macd':
        return MacdStrategy(
          fast: p['fast']!.toInt(),
          slow: p['slow']!.toInt(),
          signal: p['signal']!.toInt(),
        );
      case 'bollinger':
        return BollingerBandsStrategy(
          period: p['period']!.toInt(),
          deviations: p['deviations']!.toInt(),
        );
      case 'rsi':
        return RsiStrategy(
          period: p['period']!.toInt(),
          oversold: p['oversold']!.toInt(),
          overbought: p['overbought']!.toInt(),
        );
      case 'buyAndHold':
        return BuyAndHoldStrategy();
      default:
        throw ArgumentError('Unknown strategy type: $type');
    }
  }
}
