import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';

import '../core/services/saf_service.dart';
import '../core/utils.dart';
import 'viewer_top_bar.dart';

class CsvViewer extends StatefulWidget {
  final String uri;
  final String name;
  final int size;

  const CsvViewer({
    super.key,
    required this.uri,
    required this.name,
    required this.size,
  });

  @override
  State<CsvViewer> createState() => _CsvViewerState();
}

class _CsvViewerState extends State<CsvViewer> {
  List<List<String>> _rows = [];
  bool _loading = true;
  String? _error;
  bool _truncated = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final readSize = widget.size > textCapBytes ? textCapBytes : widget.size;
      final bytes = await SafService.instance.readBytes(
        widget.uri,
        count: readSize <= 0 ? null : readSize,
      );
      final text = utf8.decode(bytes, allowMalformed: true);
      final lines = text.split(RegExp(r'\r?\n'));
      final rows = <List<String>>[];
      for (final line in lines) {
        if (line.isEmpty) continue;
        rows.add(line.split(','));
      }
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _truncated = widget.size > textCapBytes;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ViewerTopBar(
          uri: widget.uri, name: widget.name, size: widget.size),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text('Failed to load\n$_error'))
              : Column(
                  children: [
                    if (_truncated)
                      MaterialBanner(
                        content: const Text(
                            'File larger than 5 MB. Showing first 5 MB.'),
                        actions: [
                          TextButton(
                            onPressed: () => OpenFilex.open(widget.uri),
                            child: const Text('Open with'),
                          ),
                        ],
                      ),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SingleChildScrollView(
                          child: DataTable(
                            columns: _rows.isEmpty
                                ? const [DataColumn(label: Text(''))]
                                : _rows.first
                                    .map((c) => DataColumn(label: Text(c)))
                                    .toList(),
                            rows: _rows.length <= 1
                                ? const []
                                : _rows
                                    .skip(1)
                                    .map((r) => DataRow(
                                          cells: r
                                              .map((c) => DataCell(Text(c)))
                                              .toList(),
                                        ))
                                    .toList(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
