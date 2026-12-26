import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;

import '../core/formats.dart';
import '../core/models/fs_entry.dart';
import '../core/services/media_index_service.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import 'viewer_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  List<FsEntry> _results = [];
  bool _ready = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    await MediaIndexService.instance.ensureLoaded();
    if (!mounted) return;
    setState(() => _ready = true);
  }

  void _search(String q) {
    setState(() {
      _query = q;
      _results =
          q.trim().isEmpty ? [] : MediaIndexService.instance.search(q);
    });
  }

  Future<void> _open(FsEntry e) async {
    final ext = fileExt(e.name);
    if (isOfficeExt(ext)) {
      try {
        await OpenFilex.open(e.uri);
      } catch (_) {}
      return;
    }
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewerScreen(
          uri: e.uri,
          name: e.name,
          size: e.length,
          lastModified: e.lastModified,
          folderUri: '',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          autofocus: true,
          style: AppText.fileName.copyWith(color: context.onSurfaceColor),
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: 'Search all files',
            hintStyle: AppText.fileName.copyWith(color: context.subtextColor),
          ),
          onChanged: _search,
        ),
        shape: Border(bottom: BorderSide(color: context.outlineColor)),
      ),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : _query.trim().isEmpty
              ? Center(
                  child: Text('Type a file name to search your phone',
                      style: AppText.fileName
                          .copyWith(color: context.subtextColor)),
                )
              : _results.isEmpty
                  ? Center(
                      child: Text('No files match "$_query"',
                          style: AppText.fileName
                              .copyWith(color: context.subtextColor)),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _results.length,
                      itemBuilder: (ctx, i) {
                        final e = _results[i];
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _open(e),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            constraints:
                                const BoxConstraints(minHeight: 48),
                            decoration: BoxDecoration(
                              color: context.surfaceColor,
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: context.outlineColor),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.insert_drive_file,
                                    size: 22, color: context.subtextColor),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(e.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppText.fileName.copyWith(
                                              color:
                                                  context.onSurfaceColor)),
                                      Text(
                                          '${formatBytes(e.length)} · ${p.basename(p.dirname(e.uri))}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppText.details.copyWith(
                                              color:
                                                  context.subtextColor)),
                                    ],
                                  ),
                                ),
                                Icon(Icons.chevron_right,
                                    color: context.subtextColor),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
