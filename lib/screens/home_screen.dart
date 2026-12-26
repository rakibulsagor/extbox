import 'package:material_ui/material_ui.dart';

import '../core/models/favorite_entry.dart';
import '../core/models/folder_entry.dart';
import '../core/models/recent_entry.dart';
import '../core/services/favorites_service.dart';
import '../core/services/folder_service.dart';
import '../core/services/recent_service.dart';
import '../core/services/recycle_bin_service.dart';
import '../core/services/saf_service.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import 'browser_screen.dart';
import 'favorites_screen.dart';
import 'recent_screen.dart';
import 'recycle_bin_screen.dart';
import 'settings_screen.dart';
import 'viewer_screen.dart';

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
  List<RecentEntry> _recent = [];
  List<FavoriteEntry> _favorites = [];
  int _binCount = 0;
  bool _loading = true;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    if (!_loading) setState(() => _refreshing = true);
    final f = await _folderService.load();
    final r = await RecentService.instance.load();
    final fav = await FavoritesService.instance.load();
    final bin = await RecycleBinService.instance.load();
    if (!mounted) return;
    setState(() {
      _folders = f;
      _recent = r;
      _favorites = fav;
      _binCount = bin.length;
      _loading = false;
      _refreshing = false;
    });
  }

  Future<void> _addFolder() async {
    final picked = await SafService.instance.pickDirectory();
    if (picked == null) return;
    await _folderService.add(FolderEntry(
      uri: picked.uri,
      name: picked.name,
      addedAt: DateTime.now(),
    ));
    await _reload();
  }

  Future<void> _removeFolder(FolderEntry f) async {
    await _folderService.remove(f.uri);
    await _reload();
  }

  Future<void> _clearRecent() async {
    await RecentService.instance.clear();
    await _reload();
  }

  void _openFolder(FolderEntry f) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BrowserScreen(folderUri: f.uri, folderName: f.name),
      ),
    ).then((_) => _reload());
  }

  Future<void> _openFile(String uri, String name) async {
    final stat = await SafService.instance.stat(uri);
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewerScreen(
          uri: uri,
          name: name,
          size: stat?.length ?? 0,
          lastModified: stat?.lastModified ?? 0,
          folderUri: '',
        ),
      ),
    ).then((_) => _reload());
  }

  void _push(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen))
        .then((_) => _reload());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const Icon(Icons.inventory_2, color: kGold, size: 26),
            const SizedBox(width: 8),
            Text('ExtBox',
                style: AppText.title.copyWith(color: context.onSurfaceColor)),
          ],
        ),
        shape: Border(bottom: BorderSide(color: context.outlineColor)),
        actions: [
          _topButton(context, Icons.refresh, 'Refresh', _reload),
          _topButton(
            context,
            widget.themeMode == ThemeMode.dark
                ? Icons.dark_mode
                : Icons.light_mode,
            'Toggle theme',
            () => widget.onThemeChanged(
              widget.themeMode == ThemeMode.dark
                  ? ThemeMode.light
                  : ThemeMode.dark,
            ),
          ),
          _topButton(
            context,
            Icons.settings,
            'Settings',
            () => _push(SettingsScreen(
              themeMode: widget.themeMode,
              onThemeChanged: widget.onThemeChanged,
            )),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  _sectionHeader(context, 'FOLDERS', _refreshing),
                  if (_folders.isEmpty)
                    _emptyCard(context, 'No folders added yet.',
                        'Tap the + button to grant storage access.')
                  else
                    ..._folders.map(_folderCard),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('RECENT',
                          style: AppText.detailsMedium.copyWith(
                            color: context.subtextColor,
                            letterSpacing: 0.8,
                          )),
                      if (_recent.isNotEmpty)
                        TextButton(
                          onPressed: _clearRecent,
                          child: Text('Clear',
                              style: AppText.detailsMedium
                                  .copyWith(color: context.dangerColor)),
                        ),
                    ],
                  ),
                  if (_recent.isEmpty)
                    _emptyCard(context, 'No recent files',
                        'Files you open will appear here.')
                  else
                    ..._recent.take(5).map(_recentCard),
                  if (_recent.length > 5)
                    _viewAll(context, 'View all recent', () {
                      _push(const RecentScreen());
                    }),
                  const SizedBox(height: 16),
                  _sectionHeader(context, 'FAVORITES', false),
                  if (_favorites.isEmpty)
                    _emptyCard(context, 'No favorites',
                        'Add files to favorites from the long-press menu.')
                  else
                    ..._favorites.take(5).map(_favoriteCard),
                  if (_favorites.length > 5)
                    _viewAll(context, 'View all favorites', () {
                      _push(const FavoritesScreen());
                    }),
                  const SizedBox(height: 16),
                  _sectionHeader(context, 'RECYCLE BIN', false),
                  _binCard(context),
                ],
              ),
            ),
      bottomNavigationBar: _bottomBar(context),
    );
  }

  Widget _topButton(
      BuildContext context, IconData icon, String tooltip, VoidCallback onTap) {
    return IconButton(
      tooltip: tooltip,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      icon: Icon(icon, size: 22, color: context.onSurfaceColor),
      onPressed: onTap,
    );
  }

  Widget _sectionHeader(BuildContext context, String title, bool refreshing) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(title,
              style: AppText.detailsMedium.copyWith(
                color: context.subtextColor,
                letterSpacing: 0.8,
              )),
          const SizedBox(width: 8),
          if (refreshing)
            const SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
        ],
      ),
    );
  }

  Widget _emptyCard(BuildContext context, String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.outlineColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: AppText.fileNameMedium
                  .copyWith(color: context.onSurfaceColor)),
          const SizedBox(height: 2),
          Text(subtitle,
              style: AppText.details.copyWith(color: context.subtextColor)),
        ],
      ),
    );
  }

  Widget _folderCard(FolderEntry f) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.outlineColor),
      ),
      child: ListTile(
        minTileHeight: 56,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Icon(Icons.folder, color: context.accentTextColor, size: 24),
        title: Text(f.name,
            style: AppText.fileNameMedium.copyWith(color: context.onSurfaceColor)),
        subtitle: Text(f.uri,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.details.copyWith(color: context.subtextColor)),
        trailing: IconButton(
          tooltip: 'Remove folder',
          icon: Icon(Icons.close, size: 18, color: context.subtextColor),
          onPressed: () => _removeFolder(f),
        ),
        onTap: () => _openFolder(f),
      ),
    );
  }

  IconData _iconForName(String name) {
    switch (fileKind(name)) {
      case FileKind.image:
        return Icons.image;
      case FileKind.pdf:
        return Icons.picture_as_pdf;
      case FileKind.video:
        return Icons.smart_display;
      case FileKind.audio:
        return Icons.audiotrack;
      case FileKind.text:
      case FileKind.csv:
        return Icons.description;
      default:
        return Icons.insert_drive_file;
    }
  }

  Widget _recentCard(RecentEntry e) {
    return _fileRow(
      context,
      _iconForName(e.name),
      e.name,
      formatDate(e.openedAt.millisecondsSinceEpoch),
      () => _openFile(e.uri, e.name),
    );
  }

  Widget _favoriteCard(FavoriteEntry e) {
    return _fileRow(
      context,
      Icons.star,
      e.name,
      'Favorite',
      () => _openFile(e.uri, e.name),
    );
  }

  Widget _fileRow(BuildContext context, IconData icon, String title,
      String subtitle, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.outlineColor),
      ),
      child: ListTile(
        minTileHeight: 56,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Icon(icon, size: 22, color: context.subtextColor),
        title: Text(title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.fileName.copyWith(color: context.onSurfaceColor)),
        subtitle: Text(subtitle,
            style: AppText.details.copyWith(color: context.subtextColor)),
        onTap: onTap,
      ),
    );
  }

  Widget _viewAll(BuildContext context, String label, VoidCallback onTap) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: onTap,
        child: Text(label,
            style: AppText.detailsMedium.copyWith(color: context.accentTextColor)),
      ),
    );
  }

  Widget _binCard(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.outlineColor),
      ),
      child: ListTile(
        minTileHeight: 56,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Icon(Icons.delete_outline,
            size: 22, color: context.subtextColor),
        title: Text('Recycle Bin',
            style: AppText.fileNameMedium.copyWith(color: context.onSurfaceColor)),
        subtitle: Text(
            _binCount == 0
                ? 'Empty'
                : '$_binCount item${_binCount == 1 ? '' : 's'} · auto-delete after 30 days',
            style: AppText.details.copyWith(color: context.subtextColor)),
        trailing: Icon(Icons.chevron_right, color: context.subtextColor),
        onTap: () => _push(const RecycleBinScreen()),
      ),
    );
  }

  Widget _bottomBar(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        border: Border(top: BorderSide(color: context.outlineColor)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              _navItem(context, Icons.home, 'Home', true, () {}),
              _navItem(context, Icons.history, 'Recent', false, () {
                _push(const RecentScreen());
              }),
              Expanded(
                child: Center(
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: kGold,
                        foregroundColor: Colors.black,
                        padding: EdgeInsets.zero,
                        shape: const CircleBorder(),
                      ),
                      onPressed: _addFolder,
                      child: const Icon(Icons.add, size: 26),
                    ),
                  ),
                ),
              ),
              _navItem(context, Icons.star, 'Favorites', false, () {
                _push(const FavoritesScreen());
              }),
              _navItem(context, Icons.delete_outline, 'Bin', false, () {
                _push(const RecycleBinScreen());
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(BuildContext context, IconData icon, String label,
      bool active, VoidCallback onTap) {
    final color = active ? context.accentTextColor : context.subtextColor;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 4),
              Text(label,
                  style: AppText.detailsMedium.copyWith(color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
