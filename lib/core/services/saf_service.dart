import 'dart:typed_data';

import 'package:saf_stream/saf_stream.dart';
import 'package:saf_util/saf_util.dart';

/// Single access point for SAF operations used across the app.
class SafService {
  SafService._();
  static final SafService instance = SafService._();

  final SafUtil util = SafUtil();
  final SafStream stream = SafStream();

  /// Opens the system folder picker and returns the chosen folder, or null.
  Future<SafDocumentFile?> pickDirectory() => util.pickDirectory(
        persistablePermission: true,
        writePermission: true,
      );

  Future<List<SafDocumentFile>> list(String uri) => util.list(uri);

  Future<SafDocumentFile?> stat(String uri, {bool? isDir}) =>
      util.stat(uri, isDir);

  Future<void> delete(String uri, bool isDir) => util.delete(uri, isDir);

  Future<SafDocumentFile> rename(String uri, bool isDir, String newName) =>
      util.rename(uri, isDir, newName);

  Future<bool> exists(String uri, bool isDir) => util.exists(uri, isDir);

  Future<Uint8List> readBytes(String uri, {int? start, int? count}) =>
      stream.readFileBytes(uri, start: start, count: count);

  Future<void> copyToLocal(String srcUri, String destPath) =>
      stream.copyToLocalFile(srcUri, destPath);

  Future<bool> saveThumbnail({
    required String uri,
    required int width,
    required int height,
    required String destPath,
  }) =>
      util.saveThumbnailToFile(
        uri: uri,
        width: width,
        height: height,
        destPath: destPath,
      );

  Future<bool> hasPersistedPermission(String uri) async {
    return util.hasPersistedPermission(uri);
  }
}
