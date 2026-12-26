import 'package:material_ui/material_ui.dart';

import '../core/formats.dart';
import '../core/services/media_index_service.dart';
import '../core/services/storage_service.dart';
import '../core/theme.dart';
import 'extras_screen.dart';
import 'favorites_screen.dart';
import 'format_screen.dart';
import 'recycle_bin_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';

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
  final _storage = AppStorage();
  List<String> _extraExts = [];
  bool _loading = true;
  bool _refreshing = false;
  bool _scanned = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _extraExts = await _storage.loadExtraExts();
    await MediaIndexService.instance.ensureLoaded();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _scanned = true;
    });
  }

  Future<void> _reloadExtras() async {
    final e = await _storage.loadExtraExts();
    if (!mounted) return;
    setState(() => _extraExts = e);
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _scanned = false;
    });
    MediaIndexService.instance.clear();
    await MediaIndexService.instance.ensureLoaded(force: true);
    if (!mounted) return;
    setState(() {
      _refreshing = false;
      _scanned = true;
    });
  }

  List<FormatSpec> get _formats {
    final list = <FormatSpec>[...baseFormats];
    for (final ext in _extraExts) {
      if (baseExtSet.contains(ext)) continue;
      final spec = specForExt(ext);
      if (list.any((s) => s.id == spec.id)) continue;
      list.add(spec);
    }
    return list;
  }

  void _openFormat(FormatSpec spec) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => FormatScreen(spec: spec)),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  void _openExtras() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ExtrasScreen()),
    ).then((_) => _reloadExtras());
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          themeMode: widget.themeMode,
          onThemeChanged: widget.onThemeChanged,
        ),
      ),
    );
  }

  void _openSearch() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SearchScreen()),
    ).then((_) {
      if (mounted) setState(() {});
    });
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
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: context.outlineColor),
              ),
              child: Text('Local',
                  style: AppText.detailsMedium
                      .copyWith(color: context.subtextColor)),
            ),
          ],
        ),
        shape: Border(bottom: BorderSide(color: context.outlineColor)),
        actions: [
          IconButton(
            tooltip: 'Rescan device',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: _refreshing
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: context.onSurfaceColor),
                  )
                : Icon(Icons.refresh,
                    size: 22, color: context.onSurfaceColor),
            onPressed: _refresh,
          ),
          IconButton(
            tooltip: 'Toggle theme',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(
              widget.themeMode == ThemeMode.dark
                  ? Icons.dark_mode
                  : Icons.light_mode,
              size: 22,
              color: context.onSurfaceColor,
            ),
            onPressed: () => widget.onThemeChanged(
              widget.themeMode == ThemeMode.dark
                  ? ThemeMode.light
                  : ThemeMode.dark,
            ),
          ),
          IconButton(
            tooltip: 'Search files',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(Icons.search,
                size: 22, color: context.onSurfaceColor),
            onPressed: _openSearch,
          ),
          PopupMenuButton<String>(
            tooltip: 'Menu',
            icon: Icon(Icons.menu, size: 22, color: context.onSurfaceColor),
            onSelected: (v) {
              switch (v) {
                case 'refresh':
                  _refresh();
                  break;
                case 'favorites':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const FavoritesScreen()),
                  ).then((_) {
                    if (mounted) setState(() {});
                  });
                  break;
                case 'bin':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const RecycleBinScreen()),
                  ).then((_) {
                    if (mounted) setState(() {});
                  });
                  break;
                case 'settings':
                  _openSettings();
                  break;
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'refresh', child: Text('Rescan device')),
              PopupMenuItem(value: 'favorites', child: Text('Favorites')),
              PopupMenuItem(value: 'bin', child: Text('Recycle Bin')),
              PopupMenuItem(value: 'settings', child: Text('Settings')),
            ],
          ),
        ],
      ),
      body: _loading
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text('Scanning your phone...',
                      style: AppText.details
                          .copyWith(color: context.subtextColor)),
                ],
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.28,
              ),
              itemCount: _formats.length,
              itemBuilder: (ctx, i) => _formatCard(_formats[i]),
            ),
      bottomNavigationBar: _bottomBar(context),
    );
  }

  Widget _formatCard(FormatSpec spec) {
    final count = _scanned
        ? MediaIndexService.instance.countForSpec(spec)
        : 0;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openFormat(spec),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.outlineColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(spec.icon, size: 26, color: context.accentTextColor),
            const Spacer(),
            Text(spec.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.fileNameMedium
                    .copyWith(color: context.onSurfaceColor)),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(spec.extLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.mono
                          .copyWith(color: context.subtextColor)),
                ),
                const SizedBox(width: 4),
                Text('$count file${count == 1 ? '' : 's'}',
                    style: AppText.details
                        .copyWith(color: context.subtextColor)),
              ],
            ),
          ],
        ),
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
              _navItem(context, Icons.folder, 'Extras', false, _openExtras),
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
                      onPressed: _openExtras,
                      child: const Icon(Icons.add, size: 26),
                    ),
                  ),
                ),
              ),
              _navItem(context, Icons.settings, 'Settings', false, _openSettings),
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
