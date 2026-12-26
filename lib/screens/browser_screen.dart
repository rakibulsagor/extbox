import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/services/favorites_service.dart';
import '../core/services/recycle_bin_service.dart';
import '../core/services/saf_service.dart';
import '../core/services/storage_service.dart';
import '../core/services/thumbnail_cache.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';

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

  List<dynamic> _entries = []; // SafDocumentFile
  bool _loading = true;
  String _viewMode = 'grid';
  String _sort = 'name';
  String _query = '';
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
    setState(() => _loading = true);
    try {
      final list = await _saf.list(widget.folderUri);
      if (!mounted) return;
      setState(() {
        _entries = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<dynamic> get _filtered {
    var list = List<dynamic>.from(_entries);
    if (_query.isNotEmpty) {
      final q = _query.toLowerCase();
      list = list.where((e) => (e.name as String).toLowerCase().contains(q)).toList();
    }
    list.sort((a, b) {
      switch (_sort) {
        case 'date':
          return (b.lastModified as int).compareTo(a.lastModified as int);
        case 'size':
          return (b.length as int).compareTo(a.length as int);
        case 'type':
          return fileExt(a.name as String).compareTo(fileExt(b.name as String));
        case 'name':
        default:
          return (a.name as String)
              .toLowerCase()
              .compareTo((b.name as String).toLowerCase());
      }
    });
    // Folders first.
    list.sort((a, b) {
      if (a.isDir == b.isDir) return 0;
      return a.isDir ? -1 : 1;
    });
    return list;
  }

  void _openEntry(dynamic e) {
    if (e.isDir) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BrowserScreen(folderUri: e.uri as String, folderName: e.name as String),
        ),
      ).then((_) => _reload());
      return;
    }
    if (_selectionMode) {
      _toggleSelect(e.uri as String);
      return;
    }
    // Open viewer.
    final imageUris = _filtered
        .where((x) => !x.isDir && isImageName(x.name as String))
        .map((x) => x.uri as String)
        .toList();
    final idx = imageUris.indexOf(e.uri as String);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewerScreen(
          uri: e.uri as String,
          name: e.name as String,
          size: e.length as int,
          lastModified: e.lastModified as int,
          imageUris: imageUris,
          imageIndex: idx < 0 ? 0 : idx,
          folderUri: widget.folderUri,
        ),
      ),
    );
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

  Future<void> _showActions(dynamic e) async {
    final isDir = e.isDir as bool;
    await showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.open_in_new),
              title: const Text('Open with'),
              onTap: () async {
                Navigator.pop(ctx);
                await _openWith(e.uri as String);
              },
            ),
            ListTile(
              leading: const Icon(Icons.share),
              title: const Text('Share'),
              onTap: () async {
                Navigator.pop(ctx);
                await _share([e.uri as String], [e.name as String]);
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Details'),
              onTap: () {
                Navigator.pop(ctx);
                _showDetails(e);
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('Copy path'),
              onTap: () {
                Navigator.pop(ctx);
                Clipboard.setData(ClipboardData(text: e.uri as String));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Path copied')),
                );
              },
            ),
            if (!isDir)
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text('Rename'),
                onTap: () {
                  Navigator.pop(ctx);
                  _rename(e);
                },
              ),
            if (!isDir)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Delete'),
                onTap: () {
                  Navigator.pop(ctx);
                  _deleteSingle(e);
                },
              ),
            if (!isDir)
              ListTile(
                leading: const Icon(Icons.star_outline),
                title: const Text('Add to favorites'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await FavoritesService.instance
                      .add(e.uri as String, e.name as String);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Added to favorites')),
                    );
                  }
                },
              ),
            ListTile(
              leading: const Icon(Icons.checklist),
              title: const Text('Select multiple'),
              onTap: () {
                Navigator.pop(ctx);
                setState(() {
                  _selectionMode = true;
                  _selected.add(e.uri as String);
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openWith(String uri) async {
    try {
      await OpenFilex.open(uri);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open file')),
        );
      }
    }
  }

  void _showDetails(dynamic e) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(e.name as String),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Size: ${formatBytes(e.length as int)}'),
            Text('Modified: ${formatDate(e.lastModified as int)}'),
            const SizedBox(height: 8),
            SelectableText(e.uri as String, style: const TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _rename(dynamic e) async {
    final controller = TextEditingController(text: e.name as String);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename'),
        content: TextField(controller: controller),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Rename')),
        ],
      ),
    );
    if (newName == null || newName.trim().isEmpty || newName == e.name) return;
    try {
      await _saf.rename(e.uri as String, e.isDir as bool, newName.trim());
      await _reload();
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Rename failed: $err')),
        );
      }
    }
  }

  Future<void> _deleteSingle(dynamic e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete?'),
        content: Text('Move "${e.name}" to recycle bin?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      if (e.isDir) {
        await _saf.delete(e.uri as String, true);
      } else {
        await RecycleBinService.instance.moveToBin(
          uri: e.uri as String,
          name: e.name as String,
          size: e.length as int,
        );
        await _saf.delete(e.uri as String, false);
      }
      await _reload();
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: $err')),
        );
      }
    }
  }

  Future<void> _share(List<String> uris, List<String> names) async {
    try {
      await Share.shareXFiles([
        for (int i = 0; i < uris.length; i++)
          XFile(uris[i], name: i < names.length ? names[i] : null),
      ]);
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Share failed: $err')),
        );
      }
    }
  }

  Future<void> _deleteSelected() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete selected?'),
        content: Text('Move ${_selected.length} item(s) to recycle bin?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    for (final uri in _selected.toList()) {
      final e = _entries.firstWhere((x) => x.uri == uri, orElse: () => null);
      if (e == null) continue;
      try {
        if (e.isDir) {
          await _saf.delete(uri, true);
        } else {
          await RecycleBinService.instance.moveToBin(
            uri: uri,
            name: e.name as String,
            size: e.length as int,
          );
          await _saf.delete(uri, false);
        }
      } catch (_) {}
    }
    _selected.clear();
    _selectionMode = false;
    await _reload();
  }

  Future<void> _favoriteSelected() async {
    for (final uri in _selected) {
      final e = _entries.firstWhere((x) => x.uri == uri, orElse: () => null);
      if (e != null && !e.isDir) {
        await FavoritesService.instance.add(uri, e.name as String);
      }
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Added to favorites')),
      );
    }
    _selected.clear();
    _selectionMode = false;
    setState(() {});
  }

  Future<void> _shareSelected() async {
    final uris = _selected.toList();
    final names = uris
        .map((u) => _entries.firstWhere((x) => x.uri == u).name as String)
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
      appBar: AppBar(
        title: Text(widget.folderName),
        actions: [
          IconButton(
            icon: Icon(_viewMode == 'grid' ? Icons.view_list : Icons.grid_view),
            onPressed: () async {
              _viewMode = _viewMode == 'grid' ? 'list' : 'grid';
              await _storage.saveViewMode(_viewMode);
              setState(() {});
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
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
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search in folder',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _viewMode == 'grid'
                    ? _buildGrid(items)
                    : _buildList(items),
          ),
        ],
      ),
      bottomNavigationBar: _selectionMode
          ? BottomAppBar(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.share),
                    label: const Text('Share'),
                    onPressed: _selected.isEmpty ? null : _shareSelected,
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete'),
                    onPressed: _selected.isEmpty ? null : _deleteSelected,
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.star),
                    label: const Text('Favorite'),
                    onPressed: _selected.isEmpty ? null : _favoriteSelected,
                  ),
                ],
              ),
            )
          : null,
    );
  }

  Widget _buildGrid(List<dynamic> items) {
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: items.length,
      itemBuilder: (ctx, i) => _gridItem(items[i]),
    );
  }

  Widget _gridItem(dynamic e) {
    final uri = e.uri as String;
    final selected = _selected.contains(uri);
    return GestureDetector(
      onTap: () => _openEntry(e),
      onLongPress: () => _showActions(e),
      child: Stack(
        children: [
          Card(
            child: Center(
              child: e.isDir
                  ? const Icon(Icons.folder, size: 40)
                  : _thumb(e),
            ),
          ),
          if (_selectionMode)
            Positioned(
              top: 4,
              left: 4,
              child: Checkbox(
                value: selected,
                onChanged: (_) => _toggleSelect(uri),
              ),
            ),
          Positioned(
            bottom: 4,
            left: 4,
            right: 4,
            child: Text(
              e.name as String,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _thumb(dynamic e) {
    final kind = fileKind(e.name as String);
    if (kind == FileKind.image) {
      return FutureBuilder<String?>(
        future: ThumbnailCache.instance.get(e.uri as String),
        builder: (ctx, snap) {
          if (snap.data != null) {
            return Image.file(
              // ignore: avoid_dynamic_calls
              _fileFromPath(snap.data!),
              fit: BoxFit.cover,
            );
          }
          return const Icon(Icons.image, size: 32);
        },
      );
    }
    if (kind == FileKind.video) {
      return FutureBuilder<String?>(
        future: ThumbnailCache.instance.get(e.uri as String),
        builder: (ctx, snap) {
          if (snap.data != null) {
            return Image.file(_fileFromPath(snap.data!), fit: BoxFit.cover);
          }
          return const Icon(Icons.videocam, size: 32);
        },
      );
    }
    return Icon(_iconFor(kind), size: 32);
  }

  File _fileFromPath(String path) => File(path);

  Widget _buildList(List<dynamic> items) {
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (ctx, i) {
        final e = items[i];
        final uri = e.uri as String;
        return ListTile(
          leading: e.isDir
              ? const Icon(Icons.folder)
              : Icon(_iconFor(fileKind(e.name as String))),
          title: Text(e.name as String),
          subtitle: Text(formatBytes(e.length as int)),
          trailing: _selectionMode
              ? Checkbox(
                  value: _selected.contains(uri),
                  onChanged: (_) => _toggleSelect(uri),
                )
              : null,
          onTap: () => _openEntry(e),
          onLongPress: () => _showActions(e),
        );
      },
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

