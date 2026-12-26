import 'package:material_ui/material_ui.dart';

import '../core/services/recycle_bin_service.dart';
import '../core/utils.dart';

class RecycleBinScreen extends StatefulWidget {
  const RecycleBinScreen({super.key});

  @override
  State<RecycleBinScreen> createState() => _RecycleBinScreenState();
}

class _RecycleBinScreenState extends State<RecycleBinScreen> {
  List<dynamic> _items = [];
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recycle Bin'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever),
            onPressed: () async {
              await RecycleBinService.instance.clearAll();
              await _reload();
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(child: Text('Recycle bin empty'))
              : ListView.builder(
                  itemCount: _items.length,
                  itemBuilder: (ctx, i) {
                    final e = _items[i];
                    return ListTile(
                      leading: const Icon(Icons.delete_outline),
                      title: Text(e.name as String),
                      subtitle: Text(
                          '${formatBytes(e.size as int)} • ${formatDate((e.deletedAt as DateTime).millisecondsSinceEpoch)}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.restore),
                            onPressed: () async {
                              await RecycleBinService.instance.restore(e);
                              await _reload();
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_forever),
                            onPressed: () async {
                              await RecycleBinService.instance
                                  .deletePermanently(e);
                              await _reload();
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
