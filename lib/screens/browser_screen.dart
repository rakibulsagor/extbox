import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';

import '../core/models/fs_entry.dart';
import '../core/services/favorites_service.dart';
import '../core/services/recycle_bin_service.dart';
import '../core/services/saf_service.dart';
import '../core/services/storage_service.dart';
import '../core/services/thumbnail_cache.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import 'viewer_screen.dart';

class BrowserScreen extends StatefulWidget {
  final String folderUri;
  final String folderName;

  const BrowserScreen({
    super.key,
    required this.folderUri,
    required this.folderName,
  });

  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends State<BrowserScreen> {
  final _saf = SafService.instance;
  final _storage = AppStorage();

  List<FsEntry> _entries = [];
  bool _loading = true;
  String? _error;
  String _viewMode = 'grid';
  String _sort = 'name';
  String _query = '';
  bool _showSearch = false;
  final Set<String> _selected = {};
  bool _selectionMode = false;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
    _reload();
  }

  Future<void> _loadPrefs() async {
    _viewMode = await _storage.loadViewMode();
    _sort = await _storage.loadSort();
    if (mounted) setState(() {});
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _saf.list(widget.folderUri);
      if (!mounted) return;
      setState(() {
        _entries = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not read this folder';
        _loading = false;
      });
    }
  }

  List<FsEntry> get _filtered {
    var list = List<FsEntry>.from(_entries);
    if (_query.isNotEmpty) {
      final q = _query.toLowerCase();
      list = list.where((e) => e.name.toLowerCase().contains(q)).toList();
    }
    list.sort((a, b) {
      switch (_sort) {
        case 'date':
          return b.lastModified.compareTo(a.lastModified);
        case 'size':
          return b.length.compareTo(a.length);
        case 'type':
          return fileExt(a.name).compareTo(fileExt(b.name));
        case 'name':
        default:
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      }
    });
    list.sort((a, b) {
      if (a.isDir == b.isDir) return 0;
      return a.isDir ? -1 : 1;
    });
    return list;
  }

  void _openEntry(FsEntry e) {
    if (_selectionMode) {
      _toggleSelect(e.uri);
      return;
    }
    if (e.isDir) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              BrowserScreen(folderUri: e.uri, folderName: e.name),
        ),
      ).then((_) => _reload());
      return;
    }
    final imageUris = _filtered
        .where((x) => !x.isDir && isImageName(x.name))
        .map((x) => x.uri)
        .toList();
    final idx = imageUris.indexOf(e.uri);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewerScreen(
          uri: e.uri,
          name: e.name,
          size: e.length,
          lastModified: e.lastModified,
          imageUris: imageUris,
          imageIndex: idx < 0 ? 0 : idx,
          folderUri: widget.folderUri,
        ),
      ),
    ).then((_) => _reload());
  }

  void _toggleSelect(String uri) {
    setState(() {
      if (_selected.contains(uri)) {
        _selected.remove(uri);
      } else {
        _selected.add(uri);
      }
      if (_selected.isEmpty) _selectionMode = false;
    });
  }

  FsEntry? _byUri(String uri) {
    for (final e in _entries) {
      if (e.uri == uri) return e;
    }
    return null;
  }

  Future<void> _showActions(FsEntry e) async {
    if (_selectionMode) return;
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: ctx.surfaceColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border(
            top: BorderSide(color: ctx.outlineColor),
            left: BorderSide(color: ctx.outlineColor),
            right: BorderSide(color: ctx.outlineColor),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: ctx.outlineColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(e.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.fileNameMedium
                              .copyWith(color: ctx.onSurfaceColor)),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: ctx.outlineColor),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _sheetAction(ctx, Icons.open_in_new, 'Open with', () async {
                        Navigator.pop(ctx);
                        await _openWith(e.uri);
                      }),
                      _sheetAction(ctx, Icons.share, 'Share', () async {
                        Navigator.pop(ctx);
                        await _share([e.uri], [e.name]);
                      }),
                      _sheetAction(ctx, Icons.info_outline, 'Details', () {
                        Navigator.pop(ctx);
                        _showDetails(e);
                      }),
                      _sheetAction(ctx, Icons.copy, 'Copy path', () {
                        Navigator.pop(ctx);
                        Clipboard.setData(ClipboardData(text: e.uri));
                        _snack('Path copied');
                      }),
                      if (!e.isDir)
                        _sheetAction(ctx, Icons.edit, 'Rename', () {
                          Navigator.pop(ctx);
                          _rename(e);
                        }),
                      if (!e.isDir)
                        _sheetAction(
                            ctx, Icons.delete_outline, 'Delete', () {
                          Navigator.pop(ctx);
                          _deleteSingle(e);
                        }, danger: true),
                      if (!e.isDir)
                        _sheetAction(ctx, Icons.star_outline, 'Add to favorites',
                            () async {
                          Navigator.pop(ctx);
                          await FavoritesService.instance.add(e.uri, e.name);
                          _snack('Added to favorites');
                        }),
                      _sheetAction(ctx, Icons.checklist, 'Select multiple', () {
                        Navigator.pop(ctx);
                        setState(() {
                          _selectionMode = true;
                          _selected.add(e.uri);
                        });
                      }),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sheetAction(
      BuildContext ctx, IconData icon, String label, VoidCallback onTap,
      {bool danger = false}) {
    final color = danger ? ctx.dangerColor : ctx.onSurfaceColor;
    return ListTile(
      minTileHeight: 48,
      leading: Icon(icon, size: 22, color: color),
      title: Text(label, style: AppText.fileName.copyWith(color: color)),
      onTap: onTap,
    );
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openWith(String uri) async {
    try {
      await OpenFilex.open(uri);
    } catch (_) {
      _snack('Could not open file');
    }
  }

  void _showDetails(FsEntry e) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(e.name, style: AppText.fileNameMedium),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Size: ${formatBytes(e.length)}',
                style: AppText.details.copyWith(color: ctx.subtextColor)),
            Text('Modified: ${formatDate(e.lastModified)}',
                style: AppText.details.copyWith(color: ctx.subtextColor)),
            const SizedBox(height: 8),
            SelectableText(e.uri, style: AppText.mono),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _rename(FsEntry e) async {
    final controller = TextEditingController(text: e.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: const Text('Rename')),
        ],
      ),
    );
    if (newName == null || newName.trim().isEmpty || newName.trim() == e.name) {
      return;
    }
    try {
      await _saf.rename(e.uri, e.isDir, newName.trim());
      await _reload();
    } catch (err) {
      _snack('Rename failed');
    }
  }

  Future<bool> _confirm(String title, String message) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message, style: AppText.fileName),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete', style: TextStyle(color: ctx.dangerColor)),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _moveOne(FsEntry e) async {
    if (e.isDir) {
      await _saf.delete(e.uri, true);
    } else {
      await RecycleBinService.instance
          .moveToBin(uri: e.uri, name: e.name, size: e.length);
      await _saf.delete(e.uri, false);
    }
  }

  Future<void> _deleteSingle(FsEntry e) async {
    final ok = await _confirm(
        'Delete?', 'Move "${e.name}" to the recycle bin?');
    if (!ok) return;
    try {
      await _moveOne(e);
      await _reload();
    } catch (err) {
      _snack('Delete failed');
    }
  }

  Future<void> _share(List<String> paths, List<String> names) async {
    try {
      await Share.shareXFiles([
        for (int i = 0; i < paths.length; i++)
          XFile(paths[i], name: i < names.length ? names[i] : null),
      ]);
    } catch (err) {
      _snack('Share failed');
    }
  }

  Future<void> _deleteSelected() async {
    final ok = await _confirm('Delete selected?',
        'Move ${_selected.length} item(s) to the recycle bin?');
    if (!ok) return;
    for (final uri in _selected.toList()) {
      final e = _byUri(uri);
      if (e == null) continue;
      try {
        await _moveOne(e);
      } catch (_) {}
    }
    _selected.clear();
    _selectionMode = false;
    await _reload();
  }

  Future<void> _favoriteSelected() async {
    for (final uri in _selected) {
      final e = _byUri(uri);
      if (e != null && !e.isDir) {
        await FavoritesService.instance.add(uri, e.name);
      }
    }
    _snack('Added to favorites');
    _selected.clear();
    _selectionMode = false;
    setState(() {});
  }

  Future<void> _shareSelected() async {
    final uris = _selected.toList();
    final names = uris
        .map((u) => _byUri(u)?.name ?? '')
        .where((n) => n.isNotEmpty)
        .toList();
    await _share(uris, names);
    _selected.clear();
    _selectionMode = false;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return Scaffold(
      appBar: _selectionMode ? _selectionAppBar(context) : _normalAppBar(context, items),
      body: Column(
        children: [
          if (_showSearch && !_selectionMode) _searchBar(context),
          if (!_selectionMode) _listHeader(context, items),
          Expanded(child: _content(context, items)),
        ],
      ),
      bottomNavigationBar: _selectionMode ? _selectionBar(context) : null,
    );
  }

  PreferredSizeWidget _normalAppBar(BuildContext context, List<FsEntry> items) {
    return AppBar(
      titleSpacing: 0,
      title: Row(
        children: [
          Flexible(
            child: Text(widget.folderName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.title.copyWith(color: context.onSurfaceColor)),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: context.outlineColor),
            ),
            child: Text('${items.length}',
                style: AppText.mono.copyWith(color: context.subtextColor)),
          ),
        ],
      ),
      shape: Border(bottom: BorderSide(color: context.outlineColor)),
      actions: [
        IconButton(
          tooltip: 'Refresh',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: Icon(Icons.refresh, size: 22, color: context.onSurfaceColor),
          onPressed: _reload,
        ),
        IconButton(
          tooltip: 'Search',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: Icon(
            _showSearch ? Icons.search_off : Icons.search,
            size: 22,
            color: _showSearch ? context.accentTextColor : context.onSurfaceColor,
          ),
          onPressed: () => setState(() {
            _showSearch = !_showSearch;
            if (!_showSearch) _query = '';
          }),
        ),
        IconButton(
          tooltip: 'Toggle view',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: Icon(
            _viewMode == 'grid' ? Icons.view_list : Icons.grid_view,
            size: 22,
            color: context.onSurfaceColor,
          ),
          onPressed: () async {
            _viewMode = _viewMode == 'grid' ? 'list' : 'grid';
            await _storage.saveViewMode(_viewMode);
            setState(() {});
          },
        ),
      ],
    );
  }

  PreferredSizeWidget _selectionAppBar(BuildContext context) {
    return AppBar(
      titleSpacing: 0,
      leading: IconButton(
        tooltip: 'Cancel selection',
        icon: Icon(Icons.close, color: context.onSurfaceColor),
        onPressed: () => setState(() {
          _selected.clear();
          _selectionMode = false;
        }),
      ),
      title: Text('${_selected.length} selected',
          style: AppText.title.copyWith(color: context.accentTextColor)),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Center(
            child: Text('Tap to toggle',
                style:
                    AppText.details.copyWith(color: context.subtextColor)),
          ),
        ),
      ],
      shape: Border(bottom: BorderSide(color: kGold)),
    );
  }

  Widget _searchBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        border: Border(bottom: BorderSide(color: context.outlineColor)),
      ),
      child: TextField(
        autofocus: true,
        style: AppText.fileName.copyWith(color: context.onSurfaceColor),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: context.bgColor,
          prefixIcon: Icon(Icons.search, size: 20, color: context.subtextColor),
          hintText: 'Search in folder',
          hintStyle: AppText.fileName.copyWith(color: context.subtextColor),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: context.outlineColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: kGold),
          ),
        ),
        onChanged: (v) => setState(() => _query = v),
      ),
    );
  }

  Widget _listHeader(BuildContext context, List<FsEntry> items) {
    const labels = {
      'name': 'Name (A-Z)',
      'date': 'Date',
      'size': 'Size',
      'type': 'Type',
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _query.isEmpty
                  ? '${items.length} ITEM${items.length == 1 ? '' : 'S'}'
                  : '${items.length} RESULT${items.length == 1 ? '' : 'S'}',
              style: AppText.detailsMedium.copyWith(
                color: context.subtextColor,
                letterSpacing: 0.8,
              ),
            ),
          ),
          PopupMenuButton<String>(
            initialValue: _sort,
            onSelected: (v) async {
              _sort = v;
              await _storage.saveSort(v);
              setState(() {});
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'name', child: Text('Name')),
              PopupMenuItem(value: 'date', child: Text('Date')),
              PopupMenuItem(value: 'size', child: Text('Size')),
              PopupMenuItem(value: 'type', child: Text('Type')),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.outlineColor),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.sort, size: 16, color: context.accentTextColor),
                  const SizedBox(width: 4),
                  Text(labels[_sort] ?? 'Name (A-Z)',
                      style: AppText.detailsMedium
                          .copyWith(color: context.onSurfaceColor)),
                  Icon(Icons.arrow_drop_down,
                      size: 16, color: context.subtextColor),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, List<FsEntry> items) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Text(_error!,
            style: AppText.fileName.copyWith(color: context.subtextColor)),
      );
    }
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.folder_off, size: 36, color: context.accentTextColor),
            const SizedBox(height: 8),
            Text(_query.isEmpty ? 'This folder is empty' : 'No matching files',
                style: AppText.fileNameMedium
                    .copyWith(color: context.onSurfaceColor)),
          ],
        ),
      );
    }
    return _viewMode == 'grid' ? _buildGrid(items) : _buildList(items);
  }

  Widget _buildGrid(List<FsEntry> items) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.95,
      ),
      itemCount: items.length,
      itemBuilder: (ctx, i) => _gridItem(items[i]),
    );
  }

  Widget _gridItem(FsEntry e) {
    final selected = _selected.contains(e.uri);
    return GestureDetector(
      onTap: () => _openEntry(e),
      onLongPress: () => _showActions(e),
      child: Container(
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? kGold : context.outlineColor,
            width: selected ? 2 : 1,
          ),
        ),
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      color: context.bgColor,
                      alignment: Alignment.center,
                      child: e.isDir
                          ? Icon(Icons.folder,
                              size: 40, color: context.accentTextColor)
                          : _thumb(e),
                    ),
                  ),
                  if (_selectionMode)
                    Positioned(
                      top: 4,
                      left: 4,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: selected ? kGold : context.surfaceColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: context.outlineColor),
                        ),
                        child: selected
                            ? const Icon(Icons.check,
                                size: 16, color: Colors.black)
                            : null,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(e.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.details
                    .copyWith(color: context.onSurfaceColor)),
            Text(e.isDir ? 'Folder' : formatBytes(e.length),
                style: AppText.details.copyWith(color: context.subtextColor)),
          ],
        ),
      ),
    );
  }

  Widget _thumb(FsEntry e) {
    final kind = fileKind(e.name);
    if (kind == FileKind.image) {
      return FutureBuilder<String?>(
        future: ThumbnailCache.instance.get(e.uri),
        builder: (ctx, snap) {
          if (snap.data != null) {
            return Image.file(File(snap.data!),
                fit: BoxFit.cover, width: double.infinity);
          }
          return Icon(Icons.image, size: 32, color: ctx.subtextColor);
        },
      );
    }
    if (kind == FileKind.video) {
      return FutureBuilder<String?>(
        future: ThumbnailCache.instance.get(e.uri),
        builder: (ctx, snap) {
          if (snap.data != null) {
            return Image.file(File(snap.data!),
                fit: BoxFit.cover, width: double.infinity);
          }
          return Icon(Icons.smart_display,
              size: 32, color: context.accentTextColor);
        },
      );
    }
    return Icon(_iconFor(kind), size: 32, color: context.accentTextColor);
  }

  Widget _buildList(List<FsEntry> items) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: items.length,
      itemBuilder: (ctx, i) {
        final e = items[i];
        final selected = _selected.contains(e.uri);
        return GestureDetector(
          onTap: () => _openEntry(e),
          onLongPress: () => _showActions(e),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            constraints: const BoxConstraints(minHeight: 48),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? kGold : context.outlineColor,
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  e.isDir ? Icons.folder : _iconFor(fileKind(e.name)),
                  size: 22,
                  color: e.isDir
                      ? context.accentTextColor
                      : context.subtextColor,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.fileName
                              .copyWith(color: context.onSurfaceColor)),
                      Text(e.isDir ? 'Folder' : formatBytes(e.length),
                          style: AppText.details
                              .copyWith(color: context.subtextColor)),
                    ],
                  ),
                ),
                if (_selectionMode)
                  Icon(
                    selected ? Icons.check_circle : Icons.circle_outlined,
                    size: 22,
                    color: selected ? kGold : context.subtextColor,
                  )
                else
                  Icon(Icons.chevron_right, color: context.subtextColor),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _selectionBar(BuildContext context) {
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
              _selAction(context, Icons.share, 'Share', _selected.isEmpty
                  ? null
                  : _shareSelected),
              _selAction(context, Icons.delete_outline, 'Delete',
                  _selected.isEmpty ? null : _deleteSelected,
                  danger: true),
              _selAction(context, Icons.star, 'Favorite',
                  _selected.isEmpty ? null : _favoriteSelected),
            ],
          ),
        ),
      ),
    );
  }

  Widget _selAction(BuildContext context, IconData icon, String label,
      VoidCallback? onTap, {bool danger = false}) {
    final color = onTap == null
        ? context.subtextColor
        : danger
            ? context.dangerColor
            : context.accentTextColor;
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
              Text(label, style: AppText.detailsMedium.copyWith(color: color)),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconFor(FileKind k) {
    switch (k) {
      case FileKind.pdf:
        return Icons.picture_as_pdf;
      case FileKind.audio:
        return Icons.audiotrack;
      case FileKind.text:
      case FileKind.csv:
        return Icons.description;
      case FileKind.archive:
        return Icons.insert_drive_file;
      default:
        return Icons.insert_drive_file;
    }
  }
}
