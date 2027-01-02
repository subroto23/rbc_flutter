import 'dart:io';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:rbc_flutter_professional/ui/controls.dart';
import 'package:rbc_flutter_professional/ui/feedback.dart';
import 'package:rbc_flutter_professional/ui/format.dart';
import 'package:rbc_flutter_professional/ui/layout.dart';
import 'package:share_plus/share_plus.dart';

/*
 * অ্যাপের সব ছবি: না কেটে পুরোটা দেখানো, আসার আগে হালকা কঙ্কাল, আর চাপ দিলে বড় হয়ে খোলা।
 */

class Photos {
  Photos._();

  /// পরীক্ষায় নেট ছাড়া ছবি দেওয়ার জন্য বদলানো যায়
  @visibleForTesting
  static ImageProvider Function(String url)? fake;

  static ImageProvider of(String url) => fake?.call(url) ?? CachedNetworkImageProvider(url);

  static bool valid(Object? url) => '${url ?? ''}'.trim().startsWith(RegExp('https?://'));
}

/// ছবি আসার আগে: ছবির জায়গাটুকু জুড়ে হালকা আলোর ঢেউ
class PhotoSkeleton extends StatefulWidget {
  const PhotoSkeleton({super.key});

  @override
  State<PhotoSkeleton> createState() => _PhotoSkeletonState();
}

class _PhotoSkeletonState extends State<PhotoSkeleton> with SingleTickerProviderStateMixin {
  late final _move = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.maybeDisableAnimationsOf(context) == true ? _move.stop() : _move.repeat();
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = Color.alphaBlend(C.ink.withValues(alpha: C.dark ? .08 : .07), C.surface);
    final light = Color.alphaBlend(C.ink.withValues(alpha: C.dark ? .14 : .025), C.surface);
    return RepaintBoundary(child: CustomPaint(painter: _Wave(_move, base, light), size: Size.infinite, child: const SizedBox.expand()));
  }
}

class _Wave extends CustomPainter {
  _Wave(this.at, this.base, this.light) : super(repaint: at);

  final Animation<double> at;
  final Color base, light;

  @override
  void paint(Canvas canvas, Size size) {
    final x = -1.0 + 3 * Curves.easeInOut.transform(at.value);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..shader = LinearGradient(begin: Alignment(x - 1, -.25), end: Alignment(x + 1, .25), colors: [base, light, base]).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_Wave old) => old.base != base || old.light != light;
}

/// ছবি আনা না গেলে: ক্লাবের লোগো দেওয়া ডিফল্ট ছবি
class DefaultPhoto extends StatelessWidget {
  const DefaultPhoto({super.key, this.bg});

  final Color? bg;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: bg ?? C.surface2,
        child: LayoutBuilder(builder: (_, c) {
          final size = (math.min(c.maxWidth, c.maxHeight) * .5).clamp(16.0, 96.0);
          return Center(
            child: ClipRRect(borderRadius: BorderRadius.circular(size * .18), child: Image.asset('assets/images/club_logo.jpg', width: size, height: size, fit: BoxFit.contain, semanticLabel: 'ছবিটি আনা যায়নি')),
          );
        }),
      );
}

/// নিজের আসল অনুপাতে পুরো চওড়া ছবি; কোনো অংশ কাটে না। খুব লম্বা ছবি [tallest] গুণ উচ্চতায় পুরোটাই ধরে।
class WholePhoto extends StatefulWidget {
  const WholePhoto(this.url, {super.key, this.tallest = 1.25, this.zoom = true});

  final String url;
  final double tallest;

  /// চাপ দিলে বড় হয়ে খোলে
  final bool zoom;

  @override
  State<WholePhoto> createState() => _WholePhotoState();
}

class _WholePhotoState extends State<WholePhoto> {
  /// একবার দেখা ছবির অনুপাত মনে থাকে, তাই স্ক্রল করে ফিরলে পাতা লাফায় না
  static final _ratios = <String, double>{};

  ImageStream? _stream;
  late final _listener = ImageStreamListener(_arrived, onError: (_, __) {
    if (mounted) setState(() => _failed = true);
  });
  ImageProvider? _image;
  bool _failed = false;

  void _arrived(ImageInfo info, bool _) {
    final ratio = info.image.width / info.image.height;
    info.dispose();
    if (_ratios[widget.url] != ratio && mounted) setState(() => _ratios[widget.url] = ratio);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  @override
  void didUpdateWidget(WholePhoto old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) {
      _image = null;
      _failed = false;
      _load();
    }
  }

  void _again() => setState(() {
        _failed = false;
        _image = null;
        _load();
      });

  void _load() {
    if (_image != null) return;
    // পর্দার চেয়ে বড় মাপে খুললে শুধু মেমোরি যায়; বড় করে দেখার সময় আসলটিই খোলে
    final wide = (MediaQuery.sizeOf(context).shortestSide * MediaQuery.devicePixelRatioOf(context)).clamp(480, 1440).round();
    final image = ResizeImage(Photos.of(widget.url), width: wide, policy: ResizeImagePolicy.exact);
    _image = image;
    _stream?.removeListener(_listener);
    _stream = image.resolve(createLocalImageConfiguration(context))..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, limits) {
        final w = limits.maxWidth, ratio = _ratios[widget.url];
        final h = ratio == null ? w * (_failed ? .56 : .66) : math.min(w / ratio, w * widget.tallest);
        final photo = AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: w,
            height: h,
            child: _failed
                ? const DefaultPhoto()
                : Stack(fit: StackFit.expand, children: [
                    if (ratio != null && h < w / ratio - 1) ColoredBox(color: C.surface2),
                    _Arrive(image: _image!),
                  ]),
          ),
        );
        // নেট ফিরলে চাপ দিয়ে আবার আনা যায়
        if (_failed && widget.zoom) return Tap(onTap: _again, label: 'আবার চেষ্টা করুন', child: photo);
        return widget.zoom ? TapPhoto(widget.url, child: photo) : photo;
      });
}

/// কঙ্কাল থেকে ছবি মসৃণভাবে ফুটে ওঠে
class _Arrive extends StatelessWidget {
  const _Arrive({required this.image, this.light = false});

  final ImageProvider image;
  final bool light;

  @override
  Widget build(BuildContext context) => Image(
        image: image,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        frameBuilder: (_, child, frame, now) => now
            ? child
            : Stack(fit: StackFit.expand, children: [
                AnimatedOpacity(
                  opacity: frame == null ? 1 : 0,
                  duration: const Duration(milliseconds: 260),
                  child: frame != null
                      ? null
                      : light
                          ? const Center(child: SizedBox.square(dimension: 28, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white70)))
                          : const PhotoSkeleton(),
                ),
                AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: const Duration(milliseconds: 260), curve: Curves.easeOut, child: child),
              ]),
        errorBuilder: (_, __, ___) => light ? const DefaultPhoto(bg: Colors.black) : const DefaultPhoto(),
      );
}

/// ছবির উপর চাপ দিলে বড় করে খোলে। ঠিকানা না থাকলে কিছুই হয় না।
class TapPhoto extends StatelessWidget {
  const TapPhoto(this.url, {super.key, required this.child});

  final Object? url;
  final Widget child;

  @override
  Widget build(BuildContext context) => !Photos.valid(url)
      ? child
      : Semantics(
          button: true,
          label: 'ছবি বড় করে দেখুন',
          child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => openPhotos(context, ['$url']), child: child),
        );
}

/// পুরো পর্দায় ছবি; একাধিক হলে পাশে টেনে পরেরটি।
Future<void> openPhotos(BuildContext context, List<String> urls, [int at = 0]) => Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.transparent,
        transitionDuration: const Duration(milliseconds: 200),
        reverseTransitionDuration: const Duration(milliseconds: 160),
        pageBuilder: (_, __, ___) => PhotoViewer([for (final u in urls) u.trim()], at: at),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      ),
    );

/// দুই আঙুলে বা দুবার চাপে বড়, নিচে বা উপরে টানলে বন্ধ
class PhotoViewer extends StatefulWidget {
  const PhotoViewer(this.urls, {super.key, this.at = 0});

  final List<String> urls;
  final int at;

  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  late final _pages = PageController(initialPage: widget.at);
  late int _at = widget.at;
  final _fingers = <int>{};
  bool _zoomed = false, _sending = false;
  double _drag = 0;

  /// বড় করা অবস্থায় বা দুই আঙুলে ধরলে পাতা সরে না, বন্ধও হয় না
  bool get _free => !_zoomed && _fingers.length < 2;

  void _touch(int pointer, bool down) => setState(() {
        down ? _fingers.add(pointer) : _fingers.remove(pointer);
        if (_fingers.length > 1) _drag = 0; // টানতে টানতে দ্বিতীয় আঙুল বসালে
      });

  void _dragEnd(DragEndDetails d) {
    if (_drag.abs() > 110 || d.velocity.pixelsPerSecond.dy.abs() > 900) {
      Navigator.pop(context);
    } else {
      setState(() => _drag = 0);
    }
  }

  Future<void> _share() async {
    setState(() => _sending = true);
    try {
      final file = await DefaultCacheManager().getSingleFile(widget.urls[_at]);
      final type = await _typeOf(file);
      // পাঠানোর সময় ফাইলের নাম যেন চেনা যায়
      final copy = await file.copy('${Directory.systemTemp.path}/rbc-photo.$type');
      await Share.shareXFiles([XFile(copy.path, mimeType: 'image/${type == 'jpg' ? 'jpeg' : type}')]);
    } catch (e) {
      debugPrint('share photo: $e');
      notifyError('ছবিটি শেয়ার করা যায়নি');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  static Future<String> _typeOf(File f) async {
    final h = await f.openRead(0, 12).fold<List<int>>([], (a, b) => a..addAll(b));
    if (h.length > 3 && h[0] == 0x89 && h[1] == 0x50) return 'png';
    if (h.length > 2 && h[0] == 0x47 && h[1] == 0x49) return 'gif';
    if (h.length > 11 && h[8] == 0x57 && h[9] == 0x45) return 'webp';
    return 'jpg';
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Widget _round(IconData icon, String label, VoidCallback? onTap) => Tap(
        onTap: onTap,
        label: label,
        child: Container(width: 42, height: 42, decoration: const BoxDecoration(color: Color(0x66000000), shape: BoxShape.circle), child: Icon(icon, color: Colors.white, size: 23)),
      );

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height, fade = (1 - _drag.abs() / height * 1.4).clamp(.35, 1.0);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.black, systemNavigationBarIconBrightness: Brightness.light),
      child: Material(
        color: Colors.black.withValues(alpha: fade),
        child: Stack(children: [
          Positioned.fill(
            child: Listener(
              onPointerDown: (e) => _touch(e.pointer, true),
              onPointerUp: (e) => _touch(e.pointer, false),
              onPointerCancel: (e) => _touch(e.pointer, false),
              child: GestureDetector(
                onVerticalDragUpdate: _free ? (d) => setState(() => _drag += d.delta.dy) : null,
                onVerticalDragEnd: _free ? _dragEnd : null,
                child: Transform.translate(
                  offset: Offset(0, _free ? _drag : 0),
                  child: PageView.builder(
                    controller: _pages,
                    physics: _free && widget.urls.length > 1 ? null : const NeverScrollableScrollPhysics(),
                    itemCount: widget.urls.length,
                    onPageChanged: (i) => setState(() {
                      _at = i;
                      _zoomed = false;
                    }),
                    itemBuilder: (_, i) => _Zoom(
                      key: ValueKey(i),
                      onZoom: (v) {
                        if (v != _zoomed) setState(() => _zoomed = v);
                      },
                      child: _Arrive(image: Photos.of(widget.urls[i]), light: true),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_drag == 0)
            SafeArea(
              child: Padding(
                padding: pd(10, 8),
                child: Row(children: [
                  _round(Icons.close_rounded, 'বন্ধ করুন', () => Navigator.pop(context)),
                  Expanded(child: widget.urls.length < 2 ? const SizedBox() : Text('${bn(_at + 1)} / ${bn(widget.urls.length)}', textAlign: TextAlign.center, style: ts(14, c: Colors.white))),
                  _round(Icons.share_outlined, 'ছবি শেয়ার করুন', _sending ? null : _share),
                ]),
              ),
            ),
        ]),
      ),
    );
  }
}

class _Zoom extends StatefulWidget {
  const _Zoom({super.key, required this.child, required this.onZoom});

  final Widget child;
  final ValueChanged<bool> onZoom;

  @override
  State<_Zoom> createState() => _ZoomState();
}

class _ZoomState extends State<_Zoom> with SingleTickerProviderStateMixin {
  final _view = TransformationController();
  late final AnimationController _move;
  Matrix4Tween? _path;
  Offset _spot = Offset.zero;
  bool _big = false;

  @override
  void initState() {
    super.initState();
    _move = AnimationController(vsync: this, duration: const Duration(milliseconds: 200))..addListener(() => _view.value = _path!.transform(Curves.easeOut.transform(_move.value)));
    _view.addListener(() {
      final big = _view.value.getMaxScaleOnAxis() > 1.02;
      if (big != _big) {
        setState(() => _big = big);
        widget.onZoom(big);
      }
    });
  }

  @override
  void dispose() {
    _move.dispose();
    _view.dispose();
    super.dispose();
  }

  void _toggle() {
    const k = 2.5;
    final to = _big ? Matrix4.identity() : (Matrix4.identity()..setEntry(0, 0, k)..setEntry(1, 1, k)..setEntry(0, 3, -_spot.dx * (k - 1))..setEntry(1, 3, -_spot.dy * (k - 1)));
    _path = Matrix4Tween(begin: _view.value, end: to);
    _move.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        onDoubleTapDown: (d) => _spot = d.localPosition,
        onDoubleTap: _toggle,
        child: InteractiveViewer(transformationController: _view, panEnabled: _big, maxScale: 5, minScale: 1, child: SizedBox.expand(child: widget.child)),
      );
}
