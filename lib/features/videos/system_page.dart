import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/config/app_config.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/present/stage.dart';
import 'package:rbc_flutter_professional/features/site/web_bits.dart';
import 'package:rbc_flutter_professional/features/videos/video_data.dart';
import 'package:rbc_flutter_professional/ui/video.dart';

/// সবার জন্য খোলা: নতুন তহবিল ব্যবস্থার ভিডিও ও স্লাইড (নমুনা তথ্যে)
class SystemPage extends StatefulWidget {
  const SystemPage({super.key});

  @override
  State<SystemPage> createState() => _SystemPageState();
}

class _SystemPageState extends State<SystemPage> {
  final _stage = Stage();
  late final _view = StageView(_stage, key: GlobalKey());
  bool _full = false, _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_open());
  }

  Future<void> _open() async {
    if (_stage.web == null) return;
    try {
      await _stage.open({'org': AppConfig.appName});
      _stage.build({'deck': 'system'});
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _stage.dispose();
    super.dispose();
  }

  Widget _slides() => GestureDetector(
        onHorizontalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          if (v.abs() > 120) _stage.go(_stage.index + (v < 0 ? 1 : -1));
        },
        child: Stack(fit: StackFit.expand, children: [
          _view,
          // চাপ ও টান নেটিভ অংশই ধরে
          const ColoredBox(color: Colors.transparent),
          if (_stage.slides.isEmpty)
            ColoredBox(
              color: const Color(0xFF121027),
              child: Center(child: _failed || _stage.error.isNotEmpty ? T('স্লাইড আনা যায়নি, পাতাটি আবার খুলুন।', s: 14, c: Colors.white.withValues(alpha: .7)) : const Spin(size: 28, c: Colors.white)),
            ),
        ]),
      );

  Widget _buttons() => hs([
        Btn.soft('আগের', onTap: () => _stage.go(_stage.index - 1)),
        ex(Btn(_stage.playing ? 'থামান' : 'নিজে চলুক', onTap: () => _stage.play(!_stage.playing, 14))),
        Btn.soft('পরের', onTap: () => _stage.go(_stage.index + 1)),
        IconBtn(icon: _full ? 'x' : 'grid', label: _full ? 'ছোট করুন' : 'পুরো পর্দা', onTap: () => setState(() => _full = !_full)),
      ], gap: 8);

  @override
  Widget build(BuildContext context) {
    final v = videos.first;
    return ListenableBuilder(
      listenable: _stage,
      builder: (context, _) {
        if (_full) {
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (_, __) => setState(() => _full = false),
            child: Scaffold(
              backgroundColor: const Color(0xFF121027),
              body: SafeArea(child: Column(children: [ex(_slides()), Padding(padding: pa(12), child: _buttons())])),
            ),
          );
        }
        final slides = _stage.slides, note = slides.isEmpty ? '' : slides[_stage.index.clamp(0, slides.length - 1)].note.replaceFirst(RegExp(r'^বলুন:\s*'), '');
        return WebScreen(title: 'নতুন তহবিল ব্যবস্থা', subtitle: AppConfig.appName, children: [
          const T('গ্রামবাসীর জন্য', s: 14, w: 600, c: Color(0xFFB7791F)),
          gapH(4),
          const T('সবার চোখের সামনে পূজার হিসাব', s: 27, lh: 36, w: 700),
          gapH(8),
          T('প্রণামী জমা থেকে পূজা শেষের রিপোর্ট পর্যন্ত, নতুন তহবিল ব্যবস্থা কীভাবে চলে, ভিডিওতে দেখুন, অথবা নিচের স্লাইডগুলো নিজের মতো করে উল্টে দেখুন।', s: 15, lh: 24.4, c: C.muted),
          gapH(20),
          VideoCard(heading: v.short, src: v.src, poster: v.poster, seconds: v.seconds, chapters: v.chapters),
          gapH(8),
          T('ভিডিও ও স্লাইডে নমুনা তথ্য দেখানো হয়েছে, কোনো আসল নাম বা টাকা নয়।', s: 12, c: C.muted),
          gapH(32),
          hs([ex(const T('স্লাইডগুলো নিজে দেখুন', s: 20, w: 700)), if (slides.isNotEmpty) T('${bn(_stage.index + 1)} / ${bn(slides.length)}', s: 14, c: C.muted)]),
          gapH(12),
          ClipRRect(borderRadius: BorderRadius.circular(16), child: AspectRatio(aspectRatio: 9 / 14, child: _slides())),
          gapH(12),
          _buttons(),
          if (note.isNotEmpty) ...[
            gapH(16),
            panel(vs([T('এই স্লাইডে যা বলা হচ্ছে', s: 12, w: 600, c: C.muted), gapH(6), T(note, lh: 26)]), p: pa(16)),
          ],
        ]);
      },
    );
  }
}
