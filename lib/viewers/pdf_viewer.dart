import 'package:material_ui/material_ui.dart';
import 'package:pdfx/pdfx.dart';

import '../core/services/saf_service.dart';
import 'viewer_top_bar.dart';

class PdfViewer extends StatefulWidget {
  final String uri;
  final String name;
  final int size;

  const PdfViewer({
    super.key,
    required this.uri,
    required this.name,
    required this.size,
  });

  @override
  State<PdfViewer> createState() => _PdfViewerState();
}

class _PdfViewerState extends State<PdfViewer> {
  PdfController? _controller;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final bytes = await SafService.instance.readBytes(widget.uri);
      final doc = await PdfDocument.openData(bytes);
      if (!mounted) return;
      setState(() {
        _controller = PdfController(document: Future.value(doc));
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
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ViewerTopBar(
          uri: widget.uri, name: widget.name, size: widget.size),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text('Failed to load PDF\n$_error'))
              : PdfView(controller: _controller!),
    );
  }
}
