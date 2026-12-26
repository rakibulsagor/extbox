import '../models/favorite_entry.dart';
import 'storage_service.dart';

class FavoritesService {
  FavoritesService._();
  static final FavoritesService instance = FavoritesService._();

  final _storage = AppStorage();

  Future<List<FavoriteEntry>> load() => _storage.loadFavorites();

  Future<void> add(String uri, String name) async {
    final list = await load();
    if (list.any((e) => e.uri == uri)) return;
    list.insert(0, FavoriteEntry(uri: uri, name: name));
    await _storage.saveFavorites(list);
  }

  Future<void> remove(String uri) async {
    final list = await load();
    list.removeWhere((e) => e.uri == uri);
    await _storage.saveFavorites(list);
  }

  Future<bool> isFavorite(String uri) async {
    final list = await load();
    return list.any((e) => e.uri == uri);
  }
}
