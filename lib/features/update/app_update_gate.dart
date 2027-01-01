import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/update/app_update_service.dart';
import 'package:url_launcher/url_launcher.dart';

/// পুরো অ্যাপের উপরে বসে। নতুন বিল্ড এলে আপডেট না করা পর্যন্ত অ্যাপ ঢেকে রাখে।
/// MaterialApp(builder: (context, child) => AppUpdateGate(child: child!))
class AppUpdateGate extends StatefulWidget {
  const AppUpdateGate({super.key, required this.child, this.service});

  final Widget child;
  final AppUpdateService? service;

  @override
  State<AppUpdateGate> createState() => _AppUpdateGateState();
}

String _bangla(String s) => s.replaceAllMapped(RegExp('[0-9]'), (m) => '০১২৩৪৫৬৭৮৯'[int.parse(m[0]!)]);

enum _Step { ready, downloading, needsPermission, failed }

class _AppUpdateGateState extends State<AppUpdateGate> with WidgetsBindingObserver {
  static const _recheckAfter = Duration(minutes: 15);
  static const _retryAfter = Duration(seconds: 20);

  late final AppUpdateService _service = widget.service ?? AppUpdateService();
  AppRelease? _release;
  _Step _step = _Step.ready;
  double _progress = 0;
  String? _apk;
  DateTime? _checkedAt;
  Timer? _retry;
  bool _blockedByKey = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    _retry?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (_step == _Step.needsPermission) {
      _continueAfterPermission();
    } else if (_release == null && DateTime.now().difference(_checkedAt ?? DateTime(0)) > _recheckAfter) {
      _check();
    }
  }

  Future<void> _check() async {
    _retry?.cancel();
    final AppRelease? release;
    try {
      release = await _service.requiredUpdate();
      _checkedAt = DateTime.now();
    } catch (_) {
      // ইন্টারনেট নেই বা ধীর: অ্যাপ আটকানো হয় না, তবে একটু পর পর আবার দেখা হয়
      if (mounted) _retry = Timer(_retryAfter, _check);
      return;
    }
    if (mounted && release != null && !_blockedByKey) setState(() => _release = release);
  }

  Future<void> _continueAfterPermission() async {
    if (await _service.canInstall()) await _install();
  }

  Future<void> _start() async {
    setState(() {
      _step = _Step.downloading;
      _progress = 0;
    });
    try {
      // এর মধ্যে আরও নতুন বিল্ড এলে আগের ফাইল মুছে যায়, তাই তথ্য আবার দেখা হয়
      _release = await _service.requiredUpdate() ?? _release;
      _apk = await _service.download(_release!, (p) {
        if (mounted) setState(() => _progress = p);
      });
      switch (await _service.check(_apk!)) {
        case ApkCheck.ok:
          await _install();
        case ApkCheck.broken:
          await File(_apk!).delete();
          _set(_Step.failed);
        case ApkCheck.otherKey:
          // এই ফাইল এই অ্যাপের উপর বসবে না। মানুষকে আটকে না রেখে অ্যাপ খুলে দেওয়া হয়।
          if (mounted) {
            setState(() {
              _blockedByKey = true;
              _release = null;
            });
          }
      }
    } catch (_) {
      _set(_Step.failed);
    }
  }

  Future<void> _install() async {
    try {
      if (!await _service.canInstall()) {
        _set(_Step.needsPermission);
        return;
      }
      await _service.install(_apk!);
      _set(_Step.ready);
    } catch (_) {
      _set(_Step.failed);
    }
  }

  Future<void> _openPermission() async {
    try {
      await _service.openInstallSettings();
    } catch (_) {
      _set(_Step.failed);
    }
  }

  void _set(_Step step) {
    if (mounted) setState(() => _step = step);
  }

  @override
  Widget build(BuildContext context) {
    final release = _release;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: release != null,
          child: ExcludeSemantics(excluding: release != null, child: widget.child),
        ),
        if (release != null) _screen(release),
      ],
    );
  }

  Widget _screen(AppRelease release) {
    final mb = _bangla((release.size / 1048576).toStringAsFixed(0));
    final text = switch (_step) {
      _Step.ready => 'অ্যাপের নতুন সংস্করণ এসেছে। চালিয়ে যেতে আপডেট করে নিন।',
      _Step.downloading => 'নতুন সংস্করণ নামছে, একটু অপেক্ষা করুন।',
      _Step.needsPermission => 'একবার অনুমতি দিতে হবে: পরের পাতায় “এই উৎস থেকে অনুমতি দিন” চালু করে ফিরে আসুন।',
      _Step.failed => 'আপডেট করা গেল না। ইন্টারনেট দেখে আবার চেষ্টা করুন, অথবা ব্রাউজার দিয়ে নামিয়ে নিন।',
    };
    return Material(
      color: RbcColors.primary,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(borderRadius: BorderRadius.circular(24), child: Image.asset('assets/images/icon.png', width: 96, height: 96)),
                const SizedBox(height: 24),
                const Text('আপডেট করুন', style: TextStyle(color: RbcColors.surface, fontSize: 24, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Text(text, textAlign: TextAlign.center, style: const TextStyle(color: RbcColors.surface, fontSize: 16, height: 1.5)),
                const SizedBox(height: 8),
                Text(
                  'সংস্করণ ${_bangla(release.versionName)} • $mb এমবি',
                  style: TextStyle(color: RbcColors.surface.withValues(alpha: .7)),
                ),
                const SizedBox(height: 28),
                if (_step == _Step.downloading) ...[
                  LinearProgressIndicator(
                    value: _progress,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                    color: RbcColors.accent,
                    backgroundColor: RbcColors.surface.withValues(alpha: .2),
                  ),
                  const SizedBox(height: 10),
                  Text('${_bangla((_progress * 100).toStringAsFixed(0))}%', style: const TextStyle(color: RbcColors.surface)),
                ] else
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: RbcColors.accent,
                      foregroundColor: RbcColors.primary,
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: _step == _Step.needsPermission ? _openPermission : _start,
                    child: Text(
                      switch (_step) {
                        _Step.needsPermission => 'অনুমতি দিন',
                        _Step.failed => 'আবার চেষ্টা করুন',
                        _ => 'এখনই আপডেট করুন',
                      },
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                  ),
                if (_step == _Step.failed)
                  TextButton(
                    onPressed: () => unawaited(
                      launchUrl(Uri.parse(release.url), mode: LaunchMode.externalApplication),
                    ),
                    child: const Text('ব্রাউজার দিয়ে নামান', style: TextStyle(color: RbcColors.surface)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
