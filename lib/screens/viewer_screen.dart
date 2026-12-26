import 'package:material_ui/material_ui.dart';

import '../core/services/recent_service.dart';
import '../core/utils.dart';
import '../viewers/audio_viewer.dart';
import '../viewers/csv_viewer.dart';
import '../viewers/image_viewer.dart';
import '../viewers/pdf_viewer.dart';
import '../viewers/text_viewer.dart';
import '../viewers/unsupported_viewer.dart';
import '../viewers/video_viewer.dart';

class ViewerScreen extends StatefulWidget {
  final String uri;
  final String name;
  final int size;
  final int lastModified;
  final List<String> imageUris;
  final int imageIndex;
  final String folderUri;

  const ViewerScreen({
    super.key,
    required this.uri,
    required this.name,
    required this.size,
    required this.lastModified,
    this.imageUris = const [],
    this.imageIndex = 0,
    required this.folderUri,
  });

  @override
  State<ViewerScreen> createState() => _ViewerScreenState();
}

class _ViewerScreenState extends State<ViewerScreen> {
  @override
  void initState() {
    super.initState();
    RecentService.instance.add(widget.uri, widget.name);
  }

  @override
  Widget build(BuildContext context) {
    final kind = fileKind(widget.name);
    switch (kind) {
      case FileKind.image:
        return ImageViewer(
          initialUri: widget.uri,
          name: widget.name,
          size: widget.size,
          imageUris: widget.imageUris.isEmpty ? [widget.uri] : widget.imageUris,
          initialIndex: widget.imageIndex,
        );
      case FileKind.pdf:
        return PdfViewer(uri: widget.uri, name: widget.name, size: widget.size);
      case FileKind.video:
        return VideoViewer(uri: widget.uri, name: widget.name);
      case FileKind.audio:
        return AudioViewer(uri: widget.uri, name: widget.name);
      case FileKind.text:
        return TextViewer(uri: widget.uri, name: widget.name, size: widget.size);
      case FileKind.csv:
        return CsvViewer(uri: widget.uri, name: widget.name, size: widget.size);
      default:
        return UnsupportedViewer(uri: widget.uri, name: widget.name);
    }
  }
}
