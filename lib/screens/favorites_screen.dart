import 'package:material_ui/material_ui.dart';

import '../core/models/favorite_entry.dart';
import '../core/services/favorites_service.dart';
import '../core/services/saf_service.dart';
import '../core/theme.dart';
import 'viewer_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<FavoriteEntry> _items = [];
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

  Future<void> _open(FavoriteEntry e) async {
    final stat = await SafService.instance.stat(e.uri);
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewerScreen(
          uri: e.uri,
          name: e.name,
          size: stat?.length ?? 0,
          lastModified: stat?.lastModified ?? 0,
          folderUri: '',
        ),
      ),
    ).then((_) => _reload());
  }

  Future<void> _remove(FavoriteEntry e) async {
    await FavoritesService.instance.remove(e.uri);
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Favorites',
            style: AppText.title.copyWith(color: context.onSurfaceColor)),
        shape: Border(bottom: BorderSide(color: context.outlineColor)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? Center(
                  child: Text('No favorites',
                      style: AppText.fileName
                          .copyWith(color: context.subtextColor)),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _items.length,
                  itemBuilder: (ctx, i) {
                    final e = _items[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: context.surfaceColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: context.outlineColor),
                      ),
                      child: ListTile(
                        minTileHeight: 56,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        leading: Icon(Icons.star,
                            size: 22, color: context.accentTextColor),
                        title: Text(e.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.fileName
                                .copyWith(color: context.onSurfaceColor)),
                        trailing: IconButton(
                          tooltip: 'Remove',
                          constraints: const BoxConstraints(
                              minWidth: 48, minHeight: 48),
                          icon: Icon(Icons.close,
                              size: 18, color: context.subtextColor),
                          onPressed: () => _remove(e),
                        ),
                        onTap: () => _open(e),
                      ),
                    );
                  },
                ),
    );
  }
}
