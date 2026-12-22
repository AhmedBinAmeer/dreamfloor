import 'package:flutter/foundation.dart';

import '../repositories/market_repository.dart';

/// State of the coin search screen.
class CoinSearchViewModel extends ChangeNotifier {
  CoinSearchViewModel(this._repository);

  final MarketRepository _repository;

  List<String> _all = [];
  String _query = '';
  bool _isLoading = false;
  String? _error;
  bool _isDisposed = false;

  bool get isLoading => _isLoading;
  String? get error => _error;

  /// The coins whose name contains what was typed, names starting with it first.
  List<String> get results {
    final q = _query.trim().toUpperCase();
    if (q.isEmpty) return _all;
    String name(String symbol) => symbol.substring(0, symbol.length - 4);
    final matches = _all.where((s) => name(s).contains(q)).toList();
    return [
      ...matches.where((s) => name(s).startsWith(q)),
      ...matches.where((s) => !name(s).startsWith(q)),
    ];
  }

  void search(String query) {
    _query = query;
    notifyListeners();
  }

  /// Saved list first, so search works offline; then a fresh one.
  Future<void> load() async {
    _isLoading = true;
    _error = null;
    _notify();
    try {
      _all = await _repository.cachedCoins();
      _notify();
      _all = await _repository.fetchCoins();
    } catch (e) {
      if (_all.isEmpty) _error = e.toString();
    }
    _isLoading = false;
    _notify();
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
