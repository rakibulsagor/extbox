import 'package:material_ui/material_ui.dart';
import 'package:just_audio/just_audio.dart';

import 'viewer_top_bar.dart';

class AudioViewer extends StatefulWidget {
  final String uri;
  final String name;

  const AudioViewer({super.key, required this.uri, required this.name});

  @override
  State<AudioViewer> createState() => _AudioViewerState();
}

class _AudioViewerState extends State<AudioViewer> {
  final _player = AudioPlayer();
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      await _player.setAudioSource(
        widget.uri.startsWith('content://')
            ? AudioSource.uri(Uri.parse(widget.uri))
            : AudioSource.file(widget.uri),
      );
      if (!mounted) return;
      setState(() => _loading = false);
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
    _player.stop();
    _player.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ViewerTopBar(uri: widget.uri, name: widget.name),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text('Failed to load audio\n$_error'))
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.audiotrack, size: 96),
                      const SizedBox(height: 24),
                      StreamBuilder<Duration?>(
                        stream: _player.durationStream,
                        builder: (ctx, snap) {
                          final dur = snap.data ?? Duration.zero;
                          return StreamBuilder<Duration>(
                            stream: _player.positionStream,
                            builder: (ctx, posSnap) {
                              final pos = posSnap.data ?? Duration.zero;
                              return Column(
                                children: [
                                  Slider(
                                    value: pos.inMilliseconds
                                        .clamp(0, dur.inMilliseconds)
                                        .toDouble(),
                                    max: dur.inMilliseconds.toDouble().clamp(1, double.infinity),
                                    onChanged: (v) => _player
                                        .seek(Duration(milliseconds: v.toInt())),
                                  ),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(_fmt(pos)),
                                      Text(_fmt(dur)),
                                    ],
                                  ),
                                ],
                              );
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      StreamBuilder<PlayerState>(
                        stream: _player.playerStateStream,
                        builder: (ctx, snap) {
                          final playing = snap.data?.playing ?? false;
                          return IconButton(
                            iconSize: 64,
                            icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                            onPressed: () {
                              if (playing) {
                                _player.pause();
                              } else {
                                _player.play();
                              }
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
    );
  }
}
