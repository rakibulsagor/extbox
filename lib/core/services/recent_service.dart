import '../models/recent_entry.dart';
import 'storage_service.dart';

class RecentService {
  RecentService._();
  static final RecentService instance = RecentService._();

  final _storage = AppStorage();

  Future<List<RecentEntry>> load() => _storage.loadRecent();

  Future<void> add(String uri, String name) async {
    final list = await load();
    list.removeWhere((e) => e.uri == uri);
    list.insert(0, RecentEntry(uri: uri, name: name, openedAt: DateTime.now()));
    await _storage.saveRecent(list);
  }

  Future<void> clear() => _storage.clearRecent();
}
