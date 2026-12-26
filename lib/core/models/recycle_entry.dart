/// A file moved to the in-app recycle bin.
class RecycleEntry {
  final String originalUri;
  final String name;
  final String recyclePath; // local file path in app storage
  final DateTime deletedAt;
  final int size;

  const RecycleEntry({
    required this.originalUri,
    required this.name,
    required this.recyclePath,
    required this.deletedAt,
    required this.size,
  });

  Map<String, dynamic> toJson() => {
        'originalUri': originalUri,
        'name': name,
        'recyclePath': recyclePath,
        'deletedAt': deletedAt.millisecondsSinceEpoch,
        'size': size,
      };

  factory RecycleEntry.fromJson(Map<String, dynamic> json) => RecycleEntry(
        originalUri: json['originalUri'] as String,
        name: json['name'] as String,
        recyclePath: json['recyclePath'] as String,
        deletedAt:
            DateTime.fromMillisecondsSinceEpoch(json['deletedAt'] as int),
        size: json['size'] as int,
      );
}
