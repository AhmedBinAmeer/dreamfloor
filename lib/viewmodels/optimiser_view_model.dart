import 'dart:async';

import 'package:flutter/foundation.dart';

import '../engine/optimiser.dart';

/// Starts a search. The app uses searchInIsolate; tests run it directly.
typedef OptimiserRunner = Stream<OptimiserUpdate> Function(
  OptimiserRequest request,
);

/// Progress and results of one optimiser run.
class OptimiserViewModel extends ChangeNotifier {
  OptimiserViewModel(this.request, {required this._runner});

  final OptimiserRequest request;
  final OptimiserRunner _runner;
  StreamSubscription<OptimiserUpdate>? _updates;

  int _done = 0;
  int _total = 0;
  List<OptimiserRow>? _best;
  String? _error;

  int get done => _done;
  int get total => _total;
  List<OptimiserRow>? get best => _best; // null while still searching
  String? get error => _error;

  void start() {
    _updates = _runner(request).listen(
      (update) {
        _done = update.done;
        _total = update.total;
        _best = update.best;
        notifyListeners();
      },
      onError: (Object e) {
        _error = 'The search failed: $e';
        notifyListeners();
      },
    );
  }

  // Leaving the screen cancels the stream, which kills the isolate.
  @override
  void dispose() {
    _updates?.cancel();
    super.dispose();
  }
}
