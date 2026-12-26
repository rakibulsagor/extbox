/// A favorite file reference (stored locally).
class FavoriteEntry {
  final String uri;
  final String name;

  const FavoriteEntry({required this.uri, required this.name});

  Map<String, dynamic> toJson() => {'uri': uri, 'name': name};

  factory FavoriteEntry.fromJson(Map<String, dynamic> json) =>
      FavoriteEntry(uri: json['uri'] as String, name: json['name'] as String);
}
