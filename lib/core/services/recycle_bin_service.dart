import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../models/recycle_entry.dart';
import 'saf_service.dart';
import 'storage_service.dart';

class RecycleBinService {
  RecycleBinService._();
  static final RecycleBinService instance = RecycleBinService._();

  final _storage = AppStorage();
  final _uuid = const Uuid();
  static const int purgeDays = 30;

  Directory? _dir;

  Future<Directory> _ensureDir() async {
    if (_dir != null) return _dir!;
    final base = await getApplicationDocumentsDirectory();
    final d = Directory(p.join(base.path, 'recycle_bin'));
    if (!await d.exists()) await d.create(recursive: true);
    _dir = d;
    return d;
  }

  Future<List<RecycleEntry>> load() async {
    final entries = await _storage.loadRecycle();
    // Auto-purge older than 30 days.
    final now = DateTime.now();
    final kept = <RecycleEntry>[];
    for (final e in entries) {
      if (now.difference(e.deletedAt).inDays >= purgeDays) {
        try {
          final f = File(e.recyclePath);
          if (await f.exists()) await f.delete();
        } catch (_) {}
      } else {
        kept.add(e);
      }
    }
    if (kept.length != entries.length) {
      await _storage.saveRecycle(kept);
    }
    return kept;
  }

  /// Moves a SAF file into the recycle bin. Returns the entry.
  Future<RecycleEntry> moveToBin({
    required String uri,
    required String name,
    required int size,
  }) async {
    final d = await _ensureDir();
    final dest = p.join(d.path, '${_uuid.v4()}_$name');
    await SafService.instance.copyToLocal(uri, dest);
    final entry = RecycleEntry(
      originalUri: uri,
      name: name,
      recyclePath: dest,
      deletedAt: DateTime.now(),
      size: size,
    );
    final list = await load();
    list.insert(0, entry);
    await _storage.saveRecycle(list);
    return entry;
  }

  Future<void> deletePermanently(RecycleEntry entry) async {
    try {
      final f = File(entry.recyclePath);
      if (await f.exists()) await f.delete();
    } catch (_) {}
    final list = await load();
    list.removeWhere((e) => e.recyclePath == entry.recyclePath);
    await _storage.saveRecycle(list);
  }

  Future<void> clearAll() async {
    final list = await load();
    for (final e in list) {
      try {
        final f = File(e.recyclePath);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    await _storage.saveRecycle([]);
  }

  /// Restore a recycled file back to its original folder (best effort).
  Future<bool> restore(RecycleEntry entry) async {
    try {
      final bytes = await File(entry.recyclePath).readAsBytes();
      await SafService.instance.stream.writeFileUriBytes(
        entry.originalUri,
        bytes,
      );
      await deletePermanently(entry);
      return true;
    } catch (_) {
      return false;
    }
  }
}
