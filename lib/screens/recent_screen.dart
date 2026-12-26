import 'package:material_ui/material_ui.dart';

import '../core/models/recent_entry.dart';
import '../core/services/recent_service.dart';
import '../core/services/saf_service.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import 'viewer_screen.dart';

class RecentScreen extends StatefulWidget {
  const RecentScreen({super.key});

  @override
  State<RecentScreen> createState() => _RecentScreenState();
}

class _RecentScreenState extends State<RecentScreen> {
  List<RecentEntry> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final list = await RecentService.instance.load();
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  Future<void> _clear() async {
    await RecentService.instance.clear();
    await _reload();
  }

  Future<void> _open(RecentEntry e) async {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Recent',
            style: AppText.title.copyWith(color: context.onSurfaceColor)),
        shape: Border(bottom: BorderSide(color: context.outlineColor)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              onPressed: _items.isEmpty ? null : _clear,
              child: Text('Clear',
                  style: AppText.detailsMedium.copyWith(
                    color: _items.isEmpty
                        ? context.subtextColor
                        : context.dangerColor,
                  )),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? Center(
                  child: Text('No recent files',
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
                        leading: Icon(Icons.insert_drive_file,
                            size: 22, color: context.subtextColor),
                        title: Text(e.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.fileName
                                .copyWith(color: context.onSurfaceColor)),
                        subtitle: Text(
                            formatDate(e.openedAt.millisecondsSinceEpoch),
                            style: AppText.details
                                .copyWith(color: context.subtextColor)),
                        onTap: () => _open(e),
                      ),
                    );
                  },
                ),
    );
  }
}
