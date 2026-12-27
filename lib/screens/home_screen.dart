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
  List<String> _formatOrder = [];
  bool _loading = true;
  bool _refreshing = false;
  bool _scanned = false;
  bool _editMode = false;
  int _tab = 0; // 0 = Home, 1 = Extras

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _extraExts = await _storage.loadExtraExts();
    _formatOrder = await _storage.loadFormatOrder();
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
    if (_formatOrder.isEmpty) return list;
    final byId = {for (final s in list) s.id: s};
    final ordered = <FormatSpec>[];
    for (final id in _formatOrder) {
      final spec = byId.remove(id);
      if (spec != null) ordered.add(spec);
    }
    for (final spec in list) {
      if (byId.containsKey(spec.id)) ordered.add(spec);
    }
    return ordered;
  }

  void _toggleEdit() {
    setState(() => _editMode = !_editMode);
  }

  void _reorderFormats(int oldIndex, int newIndex) {
    final formats = _formats;
    final moved = formats.removeAt(oldIndex);
    formats.insert(newIndex, moved);
    setState(() {
      _formatOrder = formats.map((s) => s.id).toList();
    });
    _storage.saveFormatOrder(_formatOrder);
  }

  void _openFormat(FormatSpec spec) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => FormatScreen(spec: spec)),
    ).then((_) {
      if (mounted) setState(() {});
    });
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
    ).then((_) {
      if (mounted) setState(() {});
    });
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
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset('design/extbox-logo.png',
                  width: 28, height: 28, fit: BoxFit.cover),
            ),
            const SizedBox(width: 8),
            Text('ExtBox',
                style: AppText.title.copyWith(color: context.onSurfaceColor)),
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
            icon: Icon(Icons.search, size: 22, color: context.onSurfaceColor),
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
          : IndexedStack(
              index: _tab,
              children: [
                _homeTab(context),
                ExtrasView(onChanged: _reloadExtras),
              ],
            ),
      bottomNavigationBar: _bottomBar(context),
    );
  }

  Widget _homeTab(BuildContext context) {
    final formats = _formats;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_editMode
                  ? 'DRAG TO REORDER'
                  : '${formats.length} FORMATS',
                  style: AppText.detailsMedium.copyWith(
                    color: context.subtextColor,
                    letterSpacing: 0.8,
                  )),
              GestureDetector(
                onTap: _toggleEdit,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _editMode ? kGold : context.surfaceColor,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: _editMode ? kGold : context.outlineColor,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_editMode ? Icons.check : Icons.tune,
                          size: 16,
                          color: _editMode
                              ? Colors.black
                              : context.onSurfaceColor),
                      const SizedBox(width: 4),
                      Text(_editMode ? 'Done' : 'Edit',
                          style: AppText.detailsMedium.copyWith(
                            color: _editMode
                                ? Colors.black
                                : context.onSurfaceColor,
                          )),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _editMode
              ? _reorderList(context, formats)
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.32,
                  ),
                  itemCount: formats.length,
                  itemBuilder: (ctx, i) => _formatCard(formats[i]),
                ),
        ),
      ],
    );
  }

  Widget _reorderList(BuildContext context, List<FormatSpec> formats) {
    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      buildDefaultDragHandles: false,
      itemCount: formats.length,
      onReorderItem: _reorderFormats,
      proxyDecorator: (child, index, animation) => Material(
        color: Colors.transparent,
        elevation: 0,
        child: child,
      ),
      itemBuilder: (ctx, i) {
        final spec = formats[i];
        final count =
            _scanned ? MediaIndexService.instance.countForSpec(spec) : 0;
        return Container(
          key: ValueKey(spec.id),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.outlineColor),
          ),
          child: Row(
            children: [
              Icon(spec.icon, size: 22, color: context.accentTextColor),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(spec.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.fileNameMedium
                            .copyWith(color: context.onSurfaceColor)),
                    const SizedBox(height: 2),
                    Text('${spec.extLabel} · $count file${count == 1 ? '' : 's'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.details
                            .copyWith(color: context.subtextColor)),
                  ],
                ),
              ),
              ReorderableDragStartListener(
                index: i,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(Icons.drag_handle,
                      size: 24, color: context.subtextColor),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _formatCard(FormatSpec spec) {
    final count =
        _scanned ? MediaIndexService.instance.countForSpec(spec) : 0;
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
              _navItem(context, Icons.home, 'Home', _tab == 0, () {
                setState(() => _tab = 0);
              }),
              _navItem(context, Icons.folder, 'Extras', _tab == 1, () {
                setState(() => _tab = 1);
              }),
              Expanded(
                child: Center(
                  child: SizedBox(
                    width: 52,
                    height: 52,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: kGold,
                        foregroundColor: Colors.black,
                        padding: EdgeInsets.zero,
                        shape: const CircleBorder(),
                      ),
                      onPressed: () => setState(() => _tab = 1),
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
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (active)
                Positioned(
                  top: 0,
                  child: Container(
                    width: 32,
                    height: 2,
                    decoration: BoxDecoration(
                      color: kGold,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 22, color: color),
                  const SizedBox(height: 4),
                  Text(label,
                      style: AppText.detailsMedium.copyWith(color: color)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
