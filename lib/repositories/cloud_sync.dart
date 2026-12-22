import '../models/alert.dart';
import '../models/progress.dart';
import '../models/strategy_config.dart';

/// What the other repositories tell the cloud after saving locally.
abstract class CloudSync {
  Future<void> portfolioChanged();
  Future<void> strategySaved(StrategyConfig strategy);
  Future<void> strategyDeleted(StrategyConfig strategy);
  Future<void> alertSaved(Alert alert);
  Future<void> alertDeleted(Alert alert);
  Future<void> progressSaved(Progress progress);
}
