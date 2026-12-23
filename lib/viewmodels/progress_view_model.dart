import 'package:flutter/foundation.dart';

import '../engine/progress_engine.dart';
import '../models/progress.dart';
import '../repositories/progress_repository.dart';

/// The user's level, badges and streak.
class ProgressViewModel extends ChangeNotifier {
  ProgressViewModel(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final ProgressRepository _repository;
  final DateTime Function() _clock; // tests pass a fixed date
  final engine = ProgressEngine();

  Progress _progress = const Progress();
  int _levelUps = 0;

  Progress get progress => _progress;

  /// Goes up by one each time something earns a new level, so the screen
  /// can celebrate. Loading saved progress does not count.
  int get levelUps => _levelUps;
  int get streak => _progress.streakOn(_clock());
  bool get challengeDone => _progress.challengeDoneOn(_clock());
  String get challenge =>
      ProgressEngine.challenges[engine.challengeFor(_clock())]!;

  // Changes run one after another, so none of them is lost.
  Future<void> _queue = Future.value();

  Future<T> _oneAtATime<T>(Future<T> Function() task) {
    final result = _queue.then((_) => task());
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<void> load() => _oneAtATime(() async {
    _progress = await _repository.load();
    notifyListeners();
  });

  /// Returns the messages to show, such as a new badge.
  Future<List<String>> record(
    ActivityType type, {
    double totalReturn = 0,
    double maxDrawdown = 0,
  }) => _apply(
    () => engine.record(
      _progress,
      type,
      _clock(),
      totalReturn: totalReturn,
      maxDrawdown: maxDrawdown,
    ),
  );

  Future<List<String>> recordQuiz(String lesson, int score) =>
      _apply(() => engine.recordQuiz(_progress, lesson, score, _clock()));

  Future<List<String>> _apply(ProgressUpdate Function() change) {
    return _oneAtATime(() async {
      final update = change();
      await _repository.save(update.progress);
      if (update.progress.level > _progress.level) _levelUps++;
      _progress = update.progress;
      notifyListeners();
      return update.messages;
    });
  }
}
