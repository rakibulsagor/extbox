import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'saf_service.dart';

/// Generates and caches thumbnails for SAF files, capped at 200 MB.
class ThumbnailCache {
  ThumbnailCache._();
  static final ThumbnailCache instance = ThumbnailCache._();

  static const int capBytes = 200 * 1024 * 1024;
  static const int thumbWidth = 256;
  static const int thumbHeight = 256;

  Directory? _dir;

  Future<Directory> _ensureDir() async {
    if (_dir != null) return _dir!;
    final base = await getApplicationCacheDirectory();
    final d = Directory(p.join(base.path, 'thumbnails'));
    if (!await d.exists()) await d.create(recursive: true);
    _dir = d;
    return d;
  }

  String _key(String uri) {
    // Simple stable file name from uri hash.
    return uri.hashCode.toUnsigned(32).toRadixString(16);
  }

  Future<String?> pathFor(String uri) async {
    final d = await _ensureDir();
    final f = File(p.join(d.path, '${_key(uri)}.jpg'));
    if (await f.exists()) return f.path;
    return null;
  }

  /// Returns a local thumbnail path, generating it on demand. Null on failure.
  Future<String?> get(String uri) async {
    final existing = await pathFor(uri);
    if (existing != null) return existing;

    final d = await _ensureDir();
    final dest = p.join(d.path, '${_key(uri)}.jpg');
    try {
      final ok = await SafService.instance.saveThumbnail(
        uri: uri,
        width: thumbWidth,
        height: thumbHeight,
        destPath: dest,
      );
      if (!ok) return null;
      await _enforceCap();
      return dest;
    } catch (_) {
      return null;
    }
  }

  Future<void> _enforceCap() async {
    final d = await _ensureDir();
    final files = d
        .listSync()
        .whereType<File>()
        .toList();
    int total = files.fold(0, (s, f) => s + f.lengthSync());
    if (total <= capBytes) return;
    // Delete oldest first by lastModified.
    files.sort((a, b) => a.statSync().modified.compareTo(b.statSync().modified));
    for (final f in files) {
      if (total <= capBytes) break;
      final size = f.lengthSync();
      try {
        await f.delete();
        total -= size;
      } catch (_) {}
    }
  }

  /// Clears all cached thumbnails.
  Future<void> clear() async {
    final d = await _ensureDir();
    if (await d.exists()) {
      for (final e in d.listSync()) {
        try {
          await e.delete(recursive: true);
        } catch (_) {}
      }
    }
  }
}
