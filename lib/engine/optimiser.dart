/// Grid search: backtests every combination of settings and keeps the best.
/// It runs in its own isolate and sends progress messages back.
library;

import 'dart:isolate';

import '../models/candle.dart';
import '../strategies/strategy_factory.dart';
import 'backtest_engine.dart';

/// What to search.
class OptimiserRequest {
  const OptimiserRequest({
    required this.type,
    required this.candles,
    required this.startBalance,
    required this.startIndex,
  });

  final String type; // the StrategyFactory type name
  final List<Candle> candles;
  final double startBalance;
  final int startIndex;
}

/// One combination of settings and how it did.
class OptimiserRow {
  const OptimiserRow(this.params, this.run);

  final Map<String, num> params;
  final BacktestRun run;
}

/// Sent while searching; [best] is filled only in the last one.
class OptimiserUpdate {
  const OptimiserUpdate(this.done, this.total, [this.best]);

  final int done;
  final int total;
  final List<OptimiserRow>? best;
}

/// Every combination of the grid values that makes sense.
List<Map<String, num>> combinations(String type) {
  var result = <Map<String, num>>[{}];
  for (final parameter in StrategyFactory.parametersOf(type)) {
    result = [
      for (final partial in result)
        for (final value in parameter.grid) {...partial, parameter.key: value},
    ];
  }
  return result
      .where((p) => p.isNotEmpty && StrategyFactory.validate(type, p) == null)
      .toList();
}

/// Tries them all, reporting after each one. Highest return comes first.
Iterable<OptimiserUpdate> search(OptimiserRequest request) sync* {
  final all = combinations(request.type);
  final engine = BacktestEngine();
  final rows = <OptimiserRow>[];
  for (var i = 0; i < all.length; i++) {
    final strategy = StrategyFactory.create(request.type, all[i]);
    final run = engine.simulate(
      BacktestRequest(
        candles: request.candles,
        strategy: strategy,
        startBalance: request.startBalance,
        startIndex: request.startIndex,
      ),
      strategy,
    );
    rows.add(OptimiserRow(all[i], run));
    yield OptimiserUpdate(i + 1, all.length);
  }
  rows.sort((a, b) => b.run.totalReturn.compareTo(a.run.totalReturn));
  yield OptimiserUpdate(all.length, all.length, rows.take(10).toList());
}

/// compute() can only return one answer, so for progress we start an isolate
/// ourselves and listen to the messages it sends to our ReceivePort.
Stream<OptimiserUpdate> searchInIsolate(OptimiserRequest request) async* {
  final port = ReceivePort();
  final isolate = await Isolate.spawn(_work, (port.sendPort, request));
  try {
    await for (final message in port) {
      final update = message as OptimiserUpdate;
      yield update;
      if (update.best != null) break;
    }
  } finally {
    // Also runs if the listener cancels, which stops the work.
    port.close();
    isolate.kill();
  }
}

void _work((SendPort, OptimiserRequest) message) {
  final (port, request) = message;
  search(request).forEach(port.send);
}
