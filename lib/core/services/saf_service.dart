import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../models/fs_entry.dart';

/// Access point for full phone storage operations.
///
/// Uses MANAGE_EXTERNAL_STORAGE (Android 11+) or legacy read permission
/// (Android 8 to 10). Files are referenced in place by absolute path.
class SafService {
  SafService._();
  static final SafService instance = SafService._();

  static const _channel = MethodChannel('com.sagor.extbox/storage');
  String? _root;

  Future<bool> hasStoragePermission() async {
    try {
      return await _channel.invokeMethod<bool>('hasPermission') ?? false;
    } catch (_) {
      return true;
    }
  }

  Future<void> requestStoragePermission() async {
    try {
      await _channel.invokeMethod('requestPermission');
    } catch (_) {}
  }

  Future<String> storageRoot() async {
    if (_root != null) return _root!;
    try {
      _root = await _channel.invokeMethod<String>('getStorageRoot');
    } catch (_) {
      _root = null;
    }
    _root ??= '/storage/emulated/0';
    return _root!;
  }

  /// Returns the internal storage root when full access is granted.
  Future<FsEntry?> pickDirectory() async {
    if (!await hasStoragePermission()) {
      await requestStoragePermission();
      if (!await hasStoragePermission()) return null;
    }
    final root = await storageRoot();
    return FsEntry(
      uri: root,
      name: 'Internal storage',
      isDir: true,
      length: 0,
      lastModified: DateTime.now().millisecondsSinceEpoch,
    );
  }

  Future<List<FsEntry>> list(String uri) async {
    final dir = Directory(uri);
    if (!await dir.exists()) return [];
    final out = <FsEntry>[];
    try {
      await for (final entity in dir.list(followLinks: false)) {
        try {
          final name = p.basename(entity.path);
          if (name.startsWith('.')) continue;
          final stat = await entity.stat();
          out.add(FsEntry(
            uri: entity.path,
            name: name,
            isDir: stat.type == FileSystemEntityType.directory,
            length: stat.size,
            lastModified: stat.modified.millisecondsSinceEpoch,
          ));
        } catch (_) {}
      }
    } catch (_) {}
    return out;
  }

  Future<FsEntry?> stat(String uri, {bool? isDir}) async {
    try {
      final type = await FileSystemEntity.type(uri, followLinks: false);
      if (type == FileSystemEntityType.notFound) return null;
      final directory = type == FileSystemEntityType.directory;
      final stat = directory
          ? await Directory(uri).stat()
          : await File(uri).stat();
      return FsEntry(
        uri: uri,
        name: p.basename(uri),
        isDir: directory,
        length: stat.size,
        lastModified: stat.modified.millisecondsSinceEpoch,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> delete(String uri, bool isDir) async {
    if (isDir) {
      final d = Directory(uri);
      if (await d.exists()) await d.delete(recursive: true);
    } else {
      final f = File(uri);
      if (await f.exists()) await f.delete();
    }
  }

  Future<FsEntry> rename(String uri, bool isDir, String newName) async {
    final newPath = p.join(p.dirname(uri), newName);
    if (isDir) {
      await Directory(uri).rename(newPath);
    } else {
      await File(uri).rename(newPath);
    }
    final entry = await stat(newPath, isDir: isDir);
    return entry ??
        FsEntry(
          uri: newPath,
          name: newName,
          isDir: isDir,
          length: 0,
          lastModified: DateTime.now().millisecondsSinceEpoch,
        );
  }

  Future<bool> exists(String uri, bool isDir) async {
    return isDir ? Directory(uri).exists() : File(uri).exists();
  }

  Future<Uint8List> readBytes(String uri, {int? start, int? count}) async {
    final raf = await File(uri).open(mode: FileMode.read);
    try {
      if (start != null) await raf.setPosition(start);
      if (count != null) return await raf.read(count);
      final total = await raf.length();
      final remaining = total - (start ?? 0);
      if (remaining <= 0) return Uint8List(0);
      return await raf.read(remaining);
    } finally {
      await raf.close();
    }
  }

  Future<void> copyToLocal(String srcUri, String destPath) async {
    await File(srcUri).copy(destPath);
  }

  Future<void> restoreFromLocal(String localPath, String destUri) async {
    await File(localPath).copy(destUri);
  }

  Future<bool> saveThumbnail({
    required String uri,
    required int width,
    required int height,
    required String destPath,
  }) async {
    try {
      final bytes = await File(uri).readAsBytes();
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: width,
        targetHeight: height,
      );
      final frame = await codec.getNextFrame();
      final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return false;
      await File(destPath).writeAsBytes(data.buffer.asUint8List());
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> hasPersistedPermission(String uri) async => true;
}
