import 'buy_and_hold.dart';
import 'rsi.dart';
import 'sma_crossover.dart';
import 'strategy.dart';

/// One adjustable setting of a strategy: used to draw its Slider.
class ParameterSpec {
  const ParameterSpec(this.key, this.label, this.min, this.max, this.initial);

  final String key;
  final String label;
  final int min;
  final int max;
  final int initial;
}

/// Factory method pattern: callers give a type name and settings, and get the
/// right Strategy subclass without naming the class themselves.
class StrategyFactory {
  /// Type name -> name shown on screen.
  static const types = {
    'smaCrossover': 'SMA crossover',
    'rsi': 'RSI',
    'buyAndHold': 'Buy and hold',
  };

  static const _parameters = {
    'smaCrossover': [
      ParameterSpec('fast', 'Fast period', 2, 50, 10),
      ParameterSpec('slow', 'Slow period', 5, 200, 30),
    ],
    'rsi': [
      ParameterSpec('period', 'RSI period', 2, 30, 14),
      ParameterSpec('oversold', 'Oversold level (buy below)', 10, 60, 30),
      ParameterSpec('overbought', 'Overbought level (sell above)', 40, 90, 70),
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
    if (type == 'smaCrossover' && p['fast']! >= p['slow']!) {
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
