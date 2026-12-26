import 'package:material_ui/material_ui.dart';

import '../core/models/recycle_entry.dart';
import '../core/services/recycle_bin_service.dart';
import '../core/theme.dart';
import '../core/utils.dart';

class RecycleBinScreen extends StatefulWidget {
  const RecycleBinScreen({super.key});

  @override
  State<RecycleBinScreen> createState() => _RecycleBinScreenState();
}

class _RecycleBinScreenState extends State<RecycleBinScreen> {
  List<RecycleEntry> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final list = await RecycleBinService.instance.load();
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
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
            child: Text('Delete',
                style: TextStyle(color: ctx.dangerColor)),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _emptyBin() async {
    if (_items.isEmpty) return;
    if (!await _confirm('Empty bin?', 'All items will be deleted permanently.')) {
      return;
    }
    await RecycleBinService.instance.clearAll();
    await _reload();
  }

  Future<void> _deletePermanently(RecycleEntry e) async {
    if (!await _confirm('Delete permanently?', 'Remove "${e.name}" forever?')) {
      return;
    }
    await RecycleBinService.instance.deletePermanently(e);
    await _reload();
  }

  int _daysLeft(RecycleEntry e) {
    final days = RecycleBinService.purgeDays -
        DateTime.now().difference(e.deletedAt).inDays;
    return days < 0 ? 0 : days;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Recycle Bin',
            style: AppText.title.copyWith(color: context.onSurfaceColor)),
        shape: Border(bottom: BorderSide(color: context.outlineColor)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              onPressed: _items.isEmpty ? null : _emptyBin,
              child: Text('Empty bin',
                  style: AppText.detailsMedium.copyWith(
                    color: _items.isEmpty
                        ? context.subtextColor
                        : context.dangerColor,
                  )),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.outlineColor),
              ),
              child: Row(
                children: [
                  Icon(Icons.schedule, size: 20, color: context.subtextColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('Items are automatically deleted after 30 days.',
                        style: AppText.details
                            .copyWith(color: context.subtextColor)),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _items.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.folder_off,
                                size: 36, color: context.accentTextColor),
                            const SizedBox(height: 8),
                            Text('Recycle bin is empty',
                                style: AppText.fileNameMedium.copyWith(
                                    color: context.onSurfaceColor)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: _items.length,
                        itemBuilder: (ctx, i) => _itemCard(_items[i]),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _itemCard(RecycleEntry e) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.outlineColor),
      ),
      child: Row(
        children: [
          Icon(Icons.description, size: 24, color: context.subtextColor),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.fileName
                        .copyWith(color: context.onSurfaceColor)),
                Text('${formatBytes(e.size)} · ${_daysLeft(e)} days left',
                    style: AppText.details
                        .copyWith(color: context.subtextColor)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Restore',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(Icons.restore_from_trash,
                size: 20, color: context.accentTextColor),
            onPressed: () async {
              await RecycleBinService.instance.restore(e);
              await _reload();
            },
          ),
          IconButton(
            tooltip: 'Delete permanently',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(Icons.delete_forever,
                size: 20, color: context.dangerColor),
            onPressed: () => _deletePermanently(e),
          ),
        ],
      ),
    );
  }
}
