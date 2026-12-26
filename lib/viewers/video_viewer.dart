import 'dart:io';

import 'package:chewie/chewie.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import 'viewer_top_bar.dart';

class VideoViewer extends StatefulWidget {
  final String uri;
  final String name;

  const VideoViewer({super.key, required this.uri, required this.name});

  @override
  State<VideoViewer> createState() => _VideoViewerState();
}

class _VideoViewerState extends State<VideoViewer> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final vc = widget.uri.startsWith('content://')
          ? VideoPlayerController.contentUri(Uri.parse(widget.uri))
          : VideoPlayerController.file(File(widget.uri));
      await vc.initialize();
      final cc = ChewieController(
        videoPlayerController: vc,
        autoPlay: false,
        looping: false,
        allowFullScreen: true,
        allowMuting: true,
      );
      if (!mounted) {
        vc.dispose();
        cc.dispose();
        return;
      }
      setState(() {
        _videoController = vc;
        _chewieController = cc;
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
    _chewieController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ViewerTopBar(uri: widget.uri, name: widget.name),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text('Failed to load video\n$_error'))
              : (_chewieController != null
                  ? Chewie(controller: _chewieController!)
                  : const SizedBox.shrink()),
    );
  }
}
