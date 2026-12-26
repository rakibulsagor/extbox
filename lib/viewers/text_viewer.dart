import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';

import '../core/services/saf_service.dart';
import '../core/utils.dart';
import 'viewer_top_bar.dart';

class TextViewer extends StatefulWidget {
  final String uri;
  final String name;
  final int size;

  const TextViewer({
    super.key,
    required this.uri,
    required this.name,
    required this.size,
  });

  @override
  State<TextViewer> createState() => _TextViewerState();
}

class _TextViewerState extends State<TextViewer> {
  String? _text;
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
      if (!mounted) return;
      setState(() {
        _text = text;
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
                        padding: const EdgeInsets.all(12),
                        child: SelectableText(
                          _text ?? '',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
