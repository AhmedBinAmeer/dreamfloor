import 'package:flutter/foundation.dart';

import '../repositories/favourites_repository.dart';

/// Which coins are favourites. A Set, because a coin is either in it or not.
class FavouritesViewModel extends ChangeNotifier {
  FavouritesViewModel(this._repository);

  final FavouritesRepository _repository;

  Set<String> _symbols = {};

  bool isFavourite(String symbol) => _symbols.contains(symbol);
  Set<String> get symbols => _symbols;

  Future<void> load() async {
    _symbols = await _repository.load();
    notifyListeners();
  }

  /// Returns true if the coin is now a favourite.
  Future<bool> toggle(String symbol) async {
    final added = !_symbols.contains(symbol);
    if (added) {
      _symbols = {..._symbols, symbol};
      await _repository.add(symbol);
    } else {
      _symbols = {..._symbols}..remove(symbol);
      await _repository.remove(symbol);
    }
    notifyListeners();
    return added;
  }
}
