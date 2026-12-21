import '../../models/strategy_config.dart';
import '../../strategies/strategy_factory.dart';

/// "SMA crossover: fast 10, slow 30".
String describeStrategy(StrategyConfig strategy) {
  final name = StrategyFactory.types[strategy.type] ?? strategy.type;
  if (strategy.params.isEmpty) return name;
  final settings = strategy.params.entries
      .map((e) => '${e.key} ${e.value}')
      .join(', ');
  return '$name: $settings';
}
