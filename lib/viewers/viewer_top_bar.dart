import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';

import '../core/services/favorites_service.dart';
import '../core/theme.dart';
import '../core/utils.dart';

/// Stitch unified viewer top bar: back, file name, favorite, info, more.
class ViewerTopBar extends StatefulWidget implements PreferredSizeWidget {
  final String uri;
  final String name;
  final int size;

  const ViewerTopBar({
    super.key,
    required this.uri,
    required this.name,
    this.size = 0,
  });

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  State<ViewerTopBar> createState() => _ViewerTopBarState();
}

class _ViewerTopBarState extends State<ViewerTopBar> {
  bool _fav = false;

  @override
  void initState() {
    super.initState();
    _loadFav();
  }

  Future<void> _loadFav() async {
    final f = await FavoritesService.instance.isFavorite(widget.uri);
    if (mounted) setState(() => _fav = f);
  }

  Future<void> _toggleFav() async {
    if (_fav) {
      await FavoritesService.instance.remove(widget.uri);
    } else {
      await FavoritesService.instance.add(widget.uri, widget.name);
    }
    if (mounted) setState(() => _fav = !_fav);
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _showInfo() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.name, style: AppText.fileNameMedium),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.size > 0)
              Text('Size: ${formatBytes(widget.size)}',
                  style: AppText.details.copyWith(color: ctx.subtextColor)),
            const SizedBox(height: 8),
            SelectableText(widget.uri, style: AppText.mono),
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
      await OpenFilex.open(widget.uri);
    } catch (_) {
      _snack('Could not open file');
    }
  }

  Future<void> _share() async {
    try {
      await Share.shareXFiles([XFile(widget.uri, name: widget.name)]);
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
                  Clipboard.setData(ClipboardData(text: widget.uri));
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

  @override
  Widget build(BuildContext context) {
    return AppBar(
      titleSpacing: 0,
      title: Text(widget.name,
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
    );
  }
}
