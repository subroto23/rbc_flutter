import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';

/// ফোনের পুরো পর্দা টিভিতে দেখানো। কাজটি ফোনের নিজের (Cast / Smart View); অ্যাপ সেই পাতা খোলে,
/// আর টিভিতে দেখানোর সময় গোপন পাতা ঢাকে ও পর্দা জ্বালিয়ে রাখে।
class ScreenCast extends ChangeNotifier {
  ScreenCast._();

  static final instance = ScreenCast._();
  static const _channel = MethodChannel('rbc/tv_cast'), _awake = Duration(hours: 3);

  bool _listening = false, _detected = false, _started = false;
  Timer? _sleep;

  /// ফোন জানিয়েছে যে পর্দা অন্য কোথাও দেখা যাচ্ছে। Android 14 বা আগের ফোনে Google Cast হলে ফোন তা জানায় না।
  bool get detected => _detected;

  /// তাই অ্যাপ থেকে টিভি বাছতে গেলেও "দেখানো হচ্ছে" ধরা হয়, যতক্ষণ না কেউ শেষ বলে।
  bool get active => _detected || _started;

  Future<void> listen() async {
    if (_listening) return;
    _listening = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'shown') _set(detected: call.arguments == true);
    });
    _set(detected: await _ask('shown'));
  }

  /// ফোনের টিভি বাছার পাতা খোলে; এই ফোনে তেমন পাতা না থাকলে false
  Future<bool> open() => _open('open');

  /// Google Home অ্যাপ; ফোনে না থাকলে false
  Future<bool> openHomeApp() => _open('openHomeApp');

  void stop() => _set(started: false);

  Future<bool> _open(String method) async {
    final before = _started;
    _set(started: true); // পাতা খোলার আগেই ঢাকা পড়ে
    final ok = await _ask(method);
    if (!ok) _set(started: before);
    return ok;
  }

  Future<bool> _ask(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<bool>(method, arguments) ?? false;
    } catch (e) {
      debugPrint('tv_cast: $e'); // iPhone বা পরীক্ষায় এই অংশ নেই
      return false;
    }
  }

  void _set({bool? detected, bool? started}) {
    final was = active;
    // টিভির সংযোগ কাটলে অ্যাপ থেকে শুরু করা দেখানোও শেষ
    if (_detected && detected == false) _started = false;
    _detected = detected ?? _detected;
    _started = started ?? _started;
    if (was != active) {
      _ask('keepOn', active);
      _sleep?.cancel();
      // শেষ করতে ভুলে গেলে পর্দা যেন সারাদিন জ্বলে না থাকে
      _sleep = active ? Timer(_awake, () => _ask('keepOn', false)) : null;
    }
    notifyListeners();
  }
}

/// NID, ফোন নম্বর, পাসওয়ার্ডের মতো তথ্যের পাতা: টিভিতে দেখানোর সময় ঢাকা থাকে। ভেতরের লেখা হারায় না।
class TvPrivate extends StatefulWidget {
  const TvPrivate({super.key, required this.child, this.compact = false});

  final Widget child;

  /// নিচ থেকে ওঠা ছোট পাতা বা ট্যাবের জন্য: নিজের শিরোনাম-বার ছাড়া
  final bool compact;

  @override
  State<TvPrivate> createState() => _TvPrivateState();
}

class _TvPrivateState extends State<TvPrivate> {
  final _cast = ScreenCast.instance;
  bool _allowed = false;

  @override
  void initState() {
    super.initState();
    _cast.addListener(_changed);
  }

  @override
  void dispose() {
    _cast.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    setState(() {
      if (!_cast.active) _allowed = false; // পরের বার আবার জিজ্ঞেস করবে
    });
  }

  @override
  Widget build(BuildContext context) {
    final hide = _cast.active && !_allowed;
    return Stack(fit: StackFit.passthrough, children: [
      Offstage(offstage: hide, child: ExcludeFocus(excluding: hide, child: TickerMode(enabled: !hide, child: widget.child))),
      if (hide) widget.compact ? SingleChildScrollView(child: _cover(context)) : Positioned.fill(child: Scaffold(appBar: AppBar(title: const Text('পাতাটি ঢাকা আছে')), body: Center(child: SingleChildScrollView(child: _cover(context))))),
    ]);
  }

  Widget _cover(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Icon(Icons.visibility_off_rounded, size: 52, color: RbcColors.primary),
          const SizedBox(height: 14),
          const Text('পর্দা এখন টিভিতে দেখানো হচ্ছে', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: RbcColors.primary)),
          const SizedBox(height: 8),
          Text('এই পাতায় ব্যক্তিগত তথ্য আছে, তাই ঢেকে রাখা হয়েছে। খুললে ঘরের সবাই টিভিতে দেখতে পাবেন।',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.5, color: RbcColors.primary.withValues(alpha: .8))),
          const SizedBox(height: 20),
          if (!_cast.detected) ...[
            FilledButton(onPressed: _cast.stop, child: const Text('এখন টিভিতে দেখাচ্ছি না')),
            const SizedBox(height: 10),
          ],
          OutlinedButton(onPressed: () => setState(() => _allowed = true), child: const Text('তবুও খুলুন')),
          TextButton(onPressed: () => Navigator.maybePop(context), child: const Text('ফিরে যান')),
        ]),
      );
}
