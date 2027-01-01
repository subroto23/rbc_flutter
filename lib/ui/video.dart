import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:rbc_flutter_professional/ui/controls.dart';
import 'package:rbc_flutter_professional/ui/export.dart';
import 'package:rbc_flutter_professional/ui/format.dart';
import 'package:rbc_flutter_professional/ui/layout.dart';
import 'package:video_player/video_player.dart';

/// অধ্যায়সহ ভিডিও: চাপ না দেওয়া পর্যন্ত কিছু নামে না, তাই ডেটা খরচ হয় না।
class VideoCard extends StatefulWidget {
  const VideoCard({super.key, required this.heading, required this.src, required this.poster, required this.seconds, required this.chapters, this.startAt = 0});

  final String heading, src, poster;
  final int seconds, startAt;
  final List<(int, String)> chapters;

  @override
  State<VideoCard> createState() => _VideoCardState();
}

class _VideoCardState extends State<VideoCard> {
  VideoPlayerController? _video;
  bool _failed = false;

  Future<void> _play(int at) async {
    final old = _video;
    if (old != null && !_failed) {
      await old.seekTo(Duration(seconds: at));
      await old.play();
      return;
    }
    final v = VideoPlayerController.networkUrl(Uri.parse(widget.src));
    setState(() {
      _video = v;
      _failed = false;
    });
    try {
      await v.initialize();
      if (!mounted) return;
      if (at > 0) await v.seekTo(Duration(seconds: at));
      await v.play();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = _video;
    return box(
      vs([
        Padding(
          padding: pd(16, 12),
          child: hs([Ic('video', c: C.brand), ex(T(widget.heading, s: 15, w: 700)), T('${bn((widget.seconds / 60).round())} মিনিট', s: 12, c: C.muted)], gap: 8),
        ),
        ColoredBox(
          color: Colors.black,
          child: v != null && v.value.isInitialized && !_failed
              ? ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .78),
                  child: Center(heightFactor: 1, child: VideoStage(v)),
                )
              : AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Tap(
                    onTap: () => _play(widget.startAt),
                    label: 'ভিডিও চালান',
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CachedNetworkImage(imageUrl: widget.poster, fit: BoxFit.contain, errorWidget: (_, __, ___) => const SizedBox()),
                        Center(
                          child: _failed
                              ? const T('ভিডিও আনা যায়নি। আবার চাপ দিন।', s: 14, c: Colors.white)
                              : v != null
                                  ? const Spin(size: 36, c: Colors.white)
                                  : box(const Center(child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 40)), w: 64, h: 64, r: 64, bg: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
        hScroll([
          for (final (at, name) in widget.chapters)
            Tap(onTap: () => _play(at), child: box(T(name, s: 12, w: 600, c: C.brand), bg: C.brandA(.1), r: 99, p: pd(12, 4))),
        ], p: pd(12, 10)),
      ]),
      bg: C.surface,
      bd: C.line,
      r: 12,
      clip: true,
    );
  }
}

/// ভিডিও ও নিয়ন্ত্রণ: চাপলে বোতাম, টেনে যাওয়া, পুরো পর্দা
class VideoStage extends StatefulWidget {
  const VideoStage(this.video, {super.key, this.full = false});

  final VideoPlayerController video;
  final bool full;

  @override
  State<VideoStage> createState() => _VideoStageState();
}

class _VideoStageState extends State<VideoStage> {
  bool _show = true;
  Timer? _hide;

  VideoPlayerController get v => widget.video;

  @override
  void initState() {
    super.initState();
    _later();
  }

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  void _later() {
    _hide?.cancel();
    _hide = Timer(const Duration(seconds: 3), () {
      if (mounted && v.value.isPlaying) setState(() => _show = false);
    });
  }

  Future<void> _full() async {
    if (widget.full) return Navigator.of(context).pop();
    final wide = v.value.aspectRatio > 1;
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    if (wide) await SystemChrome.setPreferredOrientations(const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    if (mounted) {
      await Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => Scaffold(backgroundColor: Colors.black, body: Center(child: VideoStage(v, full: true))),
      ));
    }
    await SystemChrome.setPreferredOrientations(const []);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  static String _clock(Duration d) => bnDigits('${d.inMinutes}:${'${d.inSeconds % 60}'.padLeft(2, '0')}');

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: v.value.aspectRatio,
        child: GestureDetector(
          onTap: () {
            setState(() => _show = !_show);
            _later();
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              VideoPlayer(v),
              IgnorePointer(
                ignoring: !_show,
                child: AnimatedOpacity(
                  opacity: _show ? 1 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: ValueListenableBuilder(
                    valueListenable: v,
                    builder: (_, value, __) => Stack(
                      fit: StackFit.expand,
                      children: [
                        const ColoredBox(color: Color(0x40000000)),
                        Center(
                          child: value.isBuffering
                              ? const Spin(size: 36, c: Colors.white)
                              : IconButton(
                                  iconSize: 56,
                                  color: Colors.white,
                                  onPressed: () {
                                    value.isPlaying ? v.pause() : v.play();
                                    _later();
                                  },
                                  icon: Icon(value.isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded),
                                ),
                        ),
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: po(l: 12, r: 4),
                            child: hs([
                              T('${_clock(value.position)} / ${_clock(value.duration)}', s: 12, c: Colors.white),
                              ex(Padding(
                                padding: pd(10),
                                child: VideoProgressIndicator(v, allowScrubbing: true, padding: pd(0, 14), colors: const VideoProgressColors(playedColor: Colors.white, bufferedColor: Colors.white38, backgroundColor: Colors.white24)),
                              )),
                              IconButton(onPressed: _full, color: Colors.white, icon: Icon(widget.full ? Icons.fullscreen_exit : Icons.fullscreen)),
                            ]),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
