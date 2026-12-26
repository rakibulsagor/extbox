/// A file or folder on the device filesystem.
class FsEntry {
  final String uri; // absolute path
  final String name;
  final bool isDir;
  final int length;
  final int lastModified;

  const FsEntry({
    required this.uri,
    required this.name,
    required this.isDir,
    required this.length,
    required this.lastModified,
  });
}
