import 'package:material_ui/material_ui.dart';

import '../core/models/folder_entry.dart';
import '../core/services/folder_service.dart';
import '../core/services/saf_service.dart';
import '../core/theme.dart';
import 'browser_screen.dart';
import 'favorites_screen.dart';
import 'recent_screen.dart';
import 'recycle_bin_screen.dart';

class HomeScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final void Function(ThemeMode) onThemeChanged;

  const HomeScreen({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _folderService = FolderService.instance;
  List<FolderEntry> _folders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final f = await _folderService.load();
    if (!mounted) return;
    setState(() {
      _folders = f;
      _loading = false;
    });
  }

  Future<void> _addFolder() async {
    final picked = await SafService.instance.pickDirectory();
    if (picked == null) return;
    final entry = FolderEntry(
      uri: picked.uri,
      name: picked.name,
      addedAt: DateTime.now(),
    );
    await _folderService.add(entry);
    await _reload();
  }

  Future<void> _removeFolder(FolderEntry f) async {
    await _folderService.remove(f.uri);
    await _reload();
  }

  void _openFolder(FolderEntry f) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BrowserScreen(folderUri: f.uri, folderName: f.name),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ExtBox'),
        actions: [
          IconButton(
            icon: Icon(widget.themeMode == ThemeMode.dark
                ? Icons.light_mode
                : Icons.dark_mode),
            onPressed: () => widget.onThemeChanged(
              widget.themeMode == ThemeMode.dark
                  ? ThemeMode.light
                  : ThemeMode.dark,
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Folders', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (_folders.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('No folders added yet.'),
                  ),
                ..._folders.map((f) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.folder),
                        title: Text(f.name),
                        trailing: IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => _removeFolder(f),
                        ),
                        onTap: () => _openFolder(f),
                      ),
                    )),
                const SizedBox(height: 16),
                Text('Quick links',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                _quickLink(context, Icons.history, 'Recent', () {
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const RecentScreen()));
                }),
                _quickLink(context, Icons.star, 'Favorites', () {
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const FavoritesScreen()));
                }),
                _quickLink(context, Icons.delete_outline, 'Recycle Bin', () {
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const RecycleBinScreen()));
                }),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: kGold,
        foregroundColor: Colors.black,
        onPressed: _addFolder,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _quickLink(
      BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(label),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
