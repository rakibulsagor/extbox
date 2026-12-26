import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:photo_view/photo_view.dart';
import 'package:share_plus/share_plus.dart';

import '../core/services/favorites_service.dart';
import '../core/services/saf_service.dart';
import '../core/theme.dart';
import '../core/utils.dart';

class ImageViewer extends StatefulWidget {
  final String initialUri;
  final String name;
  final int size;
  final List<String> imageUris;
  final int initialIndex;

  const ImageViewer({
    super.key,
    required this.initialUri,
    required this.name,
    this.size = 0,
    required this.imageUris,
    this.initialIndex = 0,
  });

  @override
  State<ImageViewer> createState() => _ImageViewerState();
}

class _ImageViewerState extends State<ImageViewer> {
  final Map<int, PhotoViewController> _controllers = {};
  late final PageController _pageController;
  int _index = 0;
  bool _fav = false;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.imageUris.length - 1);
    _pageController = PageController(initialPage: _index);
    _loadFav();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String get _uri => widget.imageUris[_index];
  String get _name => p.basename(_uri);

  PhotoViewController _controllerFor(int i) =>
      _controllers.putIfAbsent(i, () => PhotoViewController());

  Future<void> _loadFav() async {
    final f = await FavoritesService.instance.isFavorite(_uri);
    if (mounted) setState(() => _fav = f);
  }

  Future<void> _toggleFav() async {
    if (_fav) {
      await FavoritesService.instance.remove(_uri);
    } else {
      await FavoritesService.instance.add(_uri, _name);
    }
    if (mounted) setState(() => _fav = !_fav);
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _showInfo() {
    final size = _index == widget.initialIndex ? widget.size : 0;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_name, style: AppText.fileNameMedium),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (size > 0)
              Text('Size: ${formatBytes(size)}',
                  style: AppText.details.copyWith(color: ctx.subtextColor)),
            const SizedBox(height: 8),
            SelectableText(_uri, style: AppText.mono),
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

  Future<void> _openWith() async {
    try {
      await OpenFilex.open(_uri);
    } catch (_) {
      _snack('Could not open file');
    }
  }

  Future<void> _share() async {
    try {
      await Share.shareXFiles([XFile(_uri, name: _name)]);
    } catch (_) {
      _snack('Share failed');
    }
  }

  void _moreSheet() {
    showModalBottomSheet(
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
              ListTile(
                minTileHeight: 48,
                leading: Icon(Icons.open_in_new, color: ctx.onSurfaceColor),
                title: Text('Open with',
                    style: AppText.fileName.copyWith(color: ctx.onSurfaceColor)),
                onTap: () {
                  Navigator.pop(ctx);
                  _openWith();
                },
              ),
              ListTile(
                minTileHeight: 48,
                leading: Icon(Icons.share, color: ctx.onSurfaceColor),
                title: Text('Share',
                    style: AppText.fileName.copyWith(color: ctx.onSurfaceColor)),
                onTap: () {
                  Navigator.pop(ctx);
                  _share();
                },
              ),
              ListTile(
                minTileHeight: 48,
                leading: Icon(Icons.copy, color: ctx.onSurfaceColor),
                title: Text('Copy path',
                    style: AppText.fileName.copyWith(color: ctx.onSurfaceColor)),
                onTap: () {
                  Navigator.pop(ctx);
                  Clipboard.setData(ClipboardData(text: _uri));
                  _snack('Path copied');
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _zoom(double factor) {
    final c = _controllerFor(_index);
    final current = c.scale ?? 1.0;
    c.scale = (current * factor).clamp(1.0, 6.0);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final folder = p.basename(p.dirname(_uri));
    final total = widget.imageUris.length;
    final zoom = _controllerFor(_index).scale ?? 1.0;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(_name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.title.copyWith(color: context.onSurfaceColor)),
        shape: Border(bottom: BorderSide(color: context.outlineColor)),
        actions: [
          IconButton(
            tooltip: 'Favorite',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(
              _fav ? Icons.star : Icons.star_border,
              size: 22,
              color: _fav ? context.accentTextColor : context.onSurfaceColor,
            ),
            onPressed: _toggleFav,
          ),
          IconButton(
            tooltip: 'File details',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(Icons.info_outline,
                size: 22, color: context.onSurfaceColor),
            onPressed: _showInfo,
          ),
          IconButton(
            tooltip: 'More actions',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(Icons.more_vert, size: 22, color: context.onSurfaceColor),
            onPressed: _moreSheet,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  decoration: BoxDecoration(
                    color: context.surfaceColor,
                    border: Border.all(color: context.outlineColor),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      PageView.builder(
                        controller: _pageController,
                        itemCount: total,
                        onPageChanged: (i) {
                          setState(() => _index = i);
                          _loadFav();
                        },
                        itemBuilder: (ctx, i) => _ImagePage(
                          uri: widget.imageUris[i],
                          controller: _controllerFor(i),
                        ),
                      ),
                      if (total > 1) ...[
                        Positioned(
                          left: 8,
                          top: 0,
                          bottom: 0,
                          child: Center(
                            child: _navButton(
                              context,
                              Icons.chevron_left,
                              () {
                                if (_index > 0) {
                                  _pageController.previousPage(
                                    duration: const Duration(milliseconds: 200),
                                    curve: Curves.easeOut,
                                  );
                                }
                              },
                            ),
                          ),
                        ),
                        Positioned(
                          right: 8,
                          top: 0,
                          bottom: 0,
                          child: Center(
                            child: _navButton(
                              context,
                              Icons.chevron_right,
                              () {
                                if (_index < total - 1) {
                                  _pageController.nextPage(
                                    duration: const Duration(milliseconds: 200),
                                    curve: Curves.easeOut,
                                  );
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(
              color: context.bgColor,
              border: Border(top: BorderSide(color: context.outlineColor)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${_index + 1} of $total in $folder',
                          style: AppText.detailsMedium
                              .copyWith(color: context.onSurfaceColor)),
                      const SizedBox(height: 2),
                      Text(
                        _index == widget.initialIndex && widget.size > 0
                            ? formatBytes(widget.size)
                            : 'Image',
                        style: AppText.details
                            .copyWith(color: context.subtextColor),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: context.surfaceColor,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: context.outlineColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _zoomButton(context, Icons.remove, () => _zoom(0.75)),
                      SizedBox(
                        width: 40,
                        child: Center(
                          child: Text('${zoom.toStringAsFixed(1)}×',
                              style: AppText.detailsMedium
                                  .copyWith(color: context.onSurfaceColor)),
                        ),
                      ),
                      _zoomButton(context, Icons.add, () => _zoom(1.33)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _navButton(BuildContext context, IconData icon, VoidCallback onTap) {
    return SizedBox(
      width: 48,
      height: 48,
      child: IconButton(
        style: IconButton.styleFrom(
          backgroundColor: const Color(0xA6000000),
          foregroundColor: Colors.white,
        ),
        icon: Icon(icon, size: 22),
        onPressed: onTap,
      ),
    );
  }

  Widget _zoomButton(BuildContext context, IconData icon, VoidCallback onTap) {
    return SizedBox(
      width: 36,
      height: 36,
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(icon, size: 18, color: context.onSurfaceColor),
        onPressed: onTap,
      ),
    );
  }
}

class _ImagePage extends StatefulWidget {
  final String uri;
  final PhotoViewController controller;

  const _ImagePage({required this.uri, required this.controller});

  @override
  State<_ImagePage> createState() => _ImagePageState();
}

class _ImagePageState extends State<_ImagePage> {
  late final Future<Uint8List> _future;

  @override
  void initState() {
    super.initState();
    _future = SafService.instance.readBytes(widget.uri);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _future,
      builder: (ctx, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError || snap.data == null) {
          return Center(
            child: Text('Failed to load',
                style: AppText.details.copyWith(color: ctx.subtextColor)),
          );
        }
        return PhotoView(
          controller: widget.controller,
          imageProvider: MemoryImage(snap.data!),
          minScale: PhotoViewComputedScale.contained,
          maxScale: PhotoViewComputedScale.covered * 4,
          backgroundDecoration: const BoxDecoration(color: Colors.transparent),
        );
      },
    );
  }
}
