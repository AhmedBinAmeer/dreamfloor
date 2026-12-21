import '../services/database_helper.dart';

/// The coins the user marked as favourites (kept on this phone only).
class FavouritesRepository {
  FavouritesRepository(this._db);

  final DatabaseHelper _db;

  Future<Set<String>> load() => _db.fetchFavourites();

  Future<void> add(String symbol) => _db.insertFavourite(symbol);

  Future<void> remove(String symbol) => _db.deleteFavourite(symbol);
}
