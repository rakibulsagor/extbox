/// A folder the user has added via SAF.
class FolderEntry {
  final String uri;
  final String name;
  final DateTime addedAt;

  const FolderEntry({
    required this.uri,
    required this.name,
    required this.addedAt,
  });

  Map<String, dynamic> toJson() => {
        'uri': uri,
        'name': name,
        'addedAt': addedAt.millisecondsSinceEpoch,
      };

  factory FolderEntry.fromJson(Map<String, dynamic> json) => FolderEntry(
        uri: json['uri'] as String,
        name: json['name'] as String,
        addedAt: DateTime.fromMillisecondsSinceEpoch(json['addedAt'] as int),
      );
}
