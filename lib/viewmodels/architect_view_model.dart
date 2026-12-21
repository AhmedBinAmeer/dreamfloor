import 'package:flutter/foundation.dart';

import '../models/strategy_config.dart';
import '../repositories/backtest_repository.dart';

/// The list of saved strategies, used by The Architect and Deeper Level.
class ArchitectViewModel extends ChangeNotifier {
  ArchitectViewModel(this._repository);

  final BacktestRepository _repository;

  List<StrategyConfig> _strategies = [];

  List<StrategyConfig> get strategies => _strategies;

  Future<void> load() async {
    _strategies = await _repository.loadStrategies();
    notifyListeners();
  }

  Future<void> save(StrategyConfig strategy) async {
    await _repository.saveStrategy(strategy);
    await load();
  }

  Future<void> delete(int id) async {
    await _repository.deleteStrategy(id);
    await load();
  }
}
