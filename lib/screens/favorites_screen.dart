import 'package:material_ui/material_ui.dart';

import '../core/services/favorites_service.dart';
import '../core/services/saf_service.dart';
import 'viewer_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<dynamic> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final list = await FavoritesService.instance.load();
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  Future<void> _open(dynamic e) async {
    final stat = await SafService.instance.stat(e.uri as String);
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewerScreen(
          uri: e.uri as String,
          name: e.name as String,
          size: stat?.length ?? 0,
          lastModified: stat?.lastModified ?? 0,
          folderUri: '',
        ),
      ),
    );
  }

  Future<void> _remove(dynamic e) async {
    await FavoritesService.instance.remove(e.uri as String);
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favorites')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(child: Text('No favorites'))
              : ListView.builder(
                  itemCount: _items.length,
                  itemBuilder: (ctx, i) {
                    final e = _items[i];
                    return ListTile(
                      leading: const Icon(Icons.star),
                      title: Text(e.name as String),
                      trailing: IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => _remove(e),
                      ),
                      onTap: () => _open(e),
                    );
                  },
                ),
    );
  }
}
