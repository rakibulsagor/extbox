import 'package:material_ui/material_ui.dart';

import '../core/services/recent_service.dart';
import '../core/services/saf_service.dart';
import '../core/utils.dart';
import 'viewer_screen.dart';

class RecentScreen extends StatefulWidget {
  const RecentScreen({super.key});

  @override
  State<RecentScreen> createState() => _RecentScreenState();
}

class _RecentScreenState extends State<RecentScreen> {
  List<dynamic> _items = [];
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

  Future<void> _open(dynamic e) async {
    final stat = await SafService.instance.stat(e.uri as String);
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewerScreen(
          uri: e.uri as String,
          name: e.name as String,
          size: stat?.length ?? 0,
          lastModified: stat?.lastModified ?? 0,
          folderUri: '',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recent'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            onPressed: () async {
              await RecentService.instance.clear();
              await _reload();
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(child: Text('No recent files'))
              : ListView.builder(
                  itemCount: _items.length,
                  itemBuilder: (ctx, i) {
                    final e = _items[i];
                    return ListTile(
                      leading: Icon(Icons.insert_drive_file),
                      title: Text(e.name as String),
                      subtitle: Text(formatDate(e.openedAt.millisecondsSinceEpoch)),
                      onTap: () => _open(e),
                    );
                  },
                ),
    );
  }
}
