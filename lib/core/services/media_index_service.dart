import 'dart:io';

import 'package:path/path.dart' as p;

import '../formats.dart';
import '../models/fs_entry.dart';
import '../utils.dart';
import 'saf_service.dart';

/// Scans the whole phone and groups files by extension.
class MediaIndexService {
  MediaIndexService._();
  static final MediaIndexService instance = MediaIndexService._();

  Map<String, List<FsEntry>> _byExt = {};
  List<FsEntry> _all = [];
  bool _loaded = false;
  bool _scanning = false;

  bool get isLoaded => _loaded;

  Future<void> ensureLoaded({bool force = false}) async {
    if (_loaded && !force) return;
    await scan();
  }

  Future<void> scan() async {
    if (_scanning) return;
    _scanning = true;
    try {
      final root = await SafService.instance.storageRoot();
      final files = <FsEntry>[];
      await _walk(Directory(root), files, 0);
      final map = <String, List<FsEntry>>{};
      for (final f in files) {
        final e = fileExt(f.name);
        if (e.isEmpty) continue;
        map.putIfAbsent(e, () => []).add(f);
      }
      _all = files;
      _byExt = map;
      _loaded = true;
    } finally {
      _scanning = false;
    }
  }

  Future<void> _walk(Directory dir, List<FsEntry> out, int depth) async {
    if (depth > 12) return;
    List<FileSystemEntity> entities;
    try {
      entities = await dir.list(followLinks: false).toList();
    } catch (_) {
      return;
    }
    for (final entity in entities) {
      try {
        final name = p.basename(entity.path);
        if (name.startsWith('.')) continue;
        if (entity is Directory) {
          if (name == 'Android' ||
              name == 'LOST.DIR' ||
              name == 'System Volume Information') {
            continue;
          }
          await _walk(entity, out, depth + 1);
        } else if (entity is File) {
          final stat = await entity.stat();
          out.add(FsEntry(
            uri: entity.path,
            name: name,
            isDir: false,
            length: stat.size,
            lastModified: stat.modified.millisecondsSinceEpoch,
          ));
        }
      } catch (_) {}
    }
  }

  List<FsEntry> filesForSpec(FormatSpec spec) {
    final out = <FsEntry>[];
    for (final e in spec.exts) {
      out.addAll(_byExt[e] ?? const []);
    }
    return out;
  }

  int countForSpec(FormatSpec spec) {
    var count = 0;
    for (final e in spec.exts) {
      count += (_byExt[e] ?? const []).length;
    }
    return count;
  }

  List<FsEntry> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    return _all
        .where((f) => f.name.toLowerCase().contains(q))
        .take(300)
        .toList();
  }

  void removeEntry(String uri) {
    _all.removeWhere((f) => f.uri == uri);
    final e = fileExt(p.basename(uri));
    _byExt[e]?.removeWhere((f) => f.uri == uri);
  }

  void replaceEntry(String oldUri, FsEntry updated) {
    removeEntry(oldUri);
    final e = fileExt(updated.name);
    if (e.isEmpty) return;
    _all.add(updated);
    _byExt.putIfAbsent(e, () => []).add(updated);
  }

  void clear() {
    _loaded = false;
    _byExt = {};
    _all = [];
  }
}
