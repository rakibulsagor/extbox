import '../models/folder_entry.dart';
import 'storage_service.dart';

class FolderService {
  FolderService._();
  static final FolderService instance = FolderService._();

  final _storage = AppStorage();

  Future<List<FolderEntry>> load() => _storage.loadFolders();

  Future<void> add(FolderEntry folder) async {
    final list = await load();
    if (list.any((e) => e.uri == folder.uri)) return;
    list.add(folder);
    await _storage.saveFolders(list);
  }

  Future<void> remove(String uri) async {
    final list = await load();
    list.removeWhere((e) => e.uri == uri);
    await _storage.saveFolders(list);
  }

  Future<void> clear() => _storage.saveFolders([]);
}
