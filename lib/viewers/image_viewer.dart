import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view.dart';

import '../core/services/saf_service.dart';

class ImageViewer extends StatefulWidget {
  final String initialUri;
  final List<String> imageUris;
  final int initialIndex;

  const ImageViewer({
    super.key,
    required this.initialUri,
    required this.imageUris,
    this.initialIndex = 0,
  });

  @override
  State<ImageViewer> createState() => _ImageViewerState();
}

class _ImageViewerState extends State<ImageViewer> {
  late final PageController _controller =
      PageController(initialPage: widget.initialIndex.clamp(0, widget.imageUris.length - 1));
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.imageUris.length - 1);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_index + 1} / ${widget.imageUris.length}'),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.imageUris.length,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (ctx, i) => _ImagePage(uri: widget.imageUris[i]),
      ),
    );
  }
}

class _ImagePage extends StatefulWidget {
  final String uri;
  const _ImagePage({required this.uri});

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
          return const Center(
              child: CircularProgressIndicator(color: Colors.white));
        }
        if (snap.hasError || snap.data == null) {
          return const Center(
              child: Text('Failed to load', style: TextStyle(color: Colors.white)));
        }
        return PhotoView(
          imageProvider: MemoryImage(snap.data!),
          minScale: PhotoViewComputedScale.contained,
          maxScale: PhotoViewComputedScale.covered * 3,
          backgroundDecoration: const BoxDecoration(color: Colors.black),
        );
      },
    );
  }
}
