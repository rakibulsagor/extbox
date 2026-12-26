/// A recently opened file (stored locally, max 50).
class RecentEntry {
  final String uri;
  final String name;
  final DateTime openedAt;

  const RecentEntry({
    required this.uri,
    required this.name,
    required this.openedAt,
  });

  Map<String, dynamic> toJson() => {
        'uri': uri,
        'name': name,
        'openedAt': openedAt.millisecondsSinceEpoch,
      };

  factory RecentEntry.fromJson(Map<String, dynamic> json) => RecentEntry(
        uri: json['uri'] as String,
        name: json['name'] as String,
        openedAt: DateTime.fromMillisecondsSinceEpoch(json['openedAt'] as int),
      );
}
