import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/config/app_config.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:rbc_flutter_professional/features/site/web_bits.dart';
import 'package:rbc_flutter_professional/features/videos/video_data.dart';
import 'package:rbc_flutter_professional/ui/video.dart';
import 'package:video_player/video_player.dart';

Widget _poster(Video v) => ColoredBox(color: Colors.black, child: CachedNetworkImage(imageUrl: AppConfig.media(v.poster), fit: BoxFit.cover, errorWidget: (_, __, ___) => const SizedBox()));
Widget _length(Video v, {double s = 12}) => box(T(videoClock(v.seconds), s: s, lh: s * 1.5, w: 600, c: Colors.white), bg: const Color(0xBF000000), r: 6, p: pd(8, 2));
void _open(BuildContext context, Video v) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => VideoScreen(v)));

class VideosScreen extends StatelessWidget {
  const VideosScreen({super.key});

  @override
  Widget build(BuildContext context) => WebScreen(title: 'ভিডিও', subtitle: AppConfig.appName, children: [
        const T('দেখুন ও জানুন', s: 14, w: 600, c: Color(0xFFB7791F)),
        gapH(4),
        const T('ভিডিও', s: 30, lh: 37.5, w: 700),
        gapH(8),
        T('রূপসী বাংলা ক্লাবের ভিডিও: নতুন তহবিল ব্যবস্থায় পূজার স্বচ্ছ হিসাব, আর দিনক্ষণ বাংলা পঞ্জিকার পরিচিতি। বাংলায়, Full HD-তে, যে কেউ যেকোনো সময় দেখতে পারেন।', s: 15, lh: 24.4, c: C.muted),
        gapH(32),
        for (final v in videos)
          Padding(
            padding: po(b: 24),
            child: Tap(
              onTap: () => _open(context, v),
              child: box(
                vs([
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Stack(fit: StackFit.expand, children: [
                      _poster(v),
                      Center(child: box(const Center(child: Icon(Icons.play_arrow_rounded, color: Color(0xFF17144A), size: 36)), w: 64, h: 64, r: 64, bg: Colors.white.withValues(alpha: .9), shadow: shadowLg)),
                      Positioned(right: 8, bottom: 8, child: _length(v)),
                    ]),
                  ),
                  Padding(
                    padding: pa(16),
                    child: vs([
                      T(v.title, s: 18, lh: 24.75, w: 700),
                      gapH(6),
                      T(v.text, s: 14, c: C.muted, max: 2),
                      gapH(12),
                      T('${bn(v.chapters.length)}টি অধ্যায় · Full HD', s: 12, w: 600, c: v.color),
                    ]),
                  ),
                ]),
                bg: C.surface,
                bd: C.line,
                r: 16,
                clip: true,
              ),
            ),
          ),
      ]);
}

/// একটি ভিডিও: প্লেয়ার, অধ্যায়ে চাপলে সেখান থেকে চলে, নিচে অন্য ভিডিও
class VideoScreen extends StatefulWidget {
  const VideoScreen(this.video, {super.key, this.at = 0});

  final Video video;
  final int at;

  @override
  State<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends State<VideoScreen> {
  final _scroll = ScrollController();
  VideoPlayerController? _player;
  bool _failed = false;
  int _now = -1;

  Video get v => widget.video;

  @override
  void dispose() {
    _scroll.dispose();
    _player?.dispose();
    super.dispose();
  }

  void _tick() {
    final s = _player!.value.position.inSeconds, i = v.chapters.lastIndexWhere((c) => s >= c.$1);
    if (mounted && i != _now && s > 0) setState(() => _now = i);
  }

  Future<void> _play(int at) async {
    final old = _player;
    if (old != null && old.value.isInitialized && !_failed) {
      await old.seekTo(Duration(seconds: at));
      return old.play();
    }
    await old?.dispose();
    final p = VideoPlayerController.networkUrl(Uri.parse(AppConfig.media(v.src)));
    setState(() {
      _player = p;
      _failed = false;
    });
    try {
      await p.initialize();
      if (!mounted) return;
      if (at > 0) await p.seekTo(Duration(seconds: at));
      p.addListener(_tick);
      await p.play();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _player;
    return WebScreen(title: 'ভিডিও', subtitle: v.short, scroll: _scroll, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: p != null && p.value.isInitialized && !_failed
            ? VideoStage(p)
            : AspectRatio(
                aspectRatio: 16 / 9,
                child: Tap(
                  label: 'ভিডিও চালান',
                  onTap: () => _play(widget.at),
                  child: Stack(fit: StackFit.expand, children: [
                    _poster(v),
                    Center(
                      child: _failed
                          ? box(const T('ভিডিও আনা যায়নি। আবার চাপ দিন।', s: 14, c: Colors.white), bg: Colors.black54, r: 8, p: pd(12, 6))
                          : p != null
                              ? const Spin(size: 36, c: Colors.white)
                              : box(const Center(child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 40)), w: 64, h: 64, r: 64, bg: Colors.black54),
                    ),
                  ]),
                ),
              ),
      ),
      gapH(20),
      T(v.title, s: 24, lh: 33, w: 700),
      gapH(8),
      wr([chip('${videoClock(v.seconds)} মিনিট', 'plain'), chip('বাংলা', 'plain'), chip('Full HD', 'plain')], gap: 8),
      gapH(16),
      T(v.text, lh: 27.6),
      if (v.more.isNotEmpty) ...[
        gapH(20),
        wr([for (final (i, (path, label)) in v.more.indexed) i == 0 ? Btn(label, onTap: () => openLink(context, path)) : Btn.soft(label, onTap: () => openLink(context, path))], gap: 12),
      ],
      gapH(32),
      const T('ভিডিওতে যা আছে', s: 20, lh: 27.5, w: 700),
      gapH(12),
      for (final (i, (s, name)) in v.chapters.indexed)
        Padding(
          padding: po(b: 6),
          child: Tap(
            onTap: () {
              _play(s);
              _scroll.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
            },
            child: box(
              hs([
                box(T(videoClock(s), s: 12, lh: 18, w: 600, c: C.brand, align: TextAlign.center), w: 48, bg: C.brandA(.1), r: 6, p: pd(4, 2)),
                ex(T(name, w: i == _now ? 600 : 400, max: 1)),
              ], gap: 12),
              bg: i == _now ? C.brandA(.08) : null,
              r: 12,
              p: pd(12, 8),
            ),
          ),
        ),
      gapH(24),
      hs([Ic('video', size: 20, c: C.ink), const T('সব ভিডিও', s: 18, w: 700)], gap: 8),
      gapH(12),
      for (final x in [v, for (final x in videos) if (x.slug != v.slug) x])
        Padding(
          padding: po(b: 12),
          child: Tap(
            onTap: x.slug == v.slug ? null : () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => VideoScreen(x))),
            child: box(
              hs([
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 160,
                    height: 90,
                    child: Stack(fit: StackFit.expand, children: [
                      _poster(x),
                      Positioned(right: 4, bottom: 4, child: _length(x, s: 11)),
                      if (x.slug == v.slug) Positioned(left: 4, top: 4, child: box(const T('চলছে', s: 11, lh: 16.5, w: 600, c: Colors.white), bg: C.solid, r: 4, p: pd(6))),
                    ]),
                  ),
                ),
                ex(vs([T(x.title, lh: 23.4, w: 600, max: 2), gapH(4), T('${bn(x.chapters.length)}টি অধ্যায়', s: 12, c: C.muted)])),
              ], gap: 12, x: top),
              bg: x.slug == v.slug ? C.brandA(.06) : null,
              bd: x.slug == v.slug ? C.brandA(.5) : C.line,
              r: 16,
              p: pa(8),
            ),
          ),
        ),
    ]);
  }
}
