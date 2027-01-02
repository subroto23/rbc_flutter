import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/update/app_update_service.dart';
import 'package:url_launcher/url_launcher.dart';

enum _Step { ready, downloading, needsPermission, failed, opened, notInstalled }

/// আপডেট নামানো ও ইন্সটলের পুরো কাজ: গাঢ় পটে লেখা, অগ্রগতি ও বোতাম।
/// বাধ্যতামূলক আপডেটের পর্দা আর নিজে আপডেট করার পাতা দুটোই এটি দেখায়।
class AppUpdatePanel extends StatefulWidget {
  const AppUpdatePanel({super.key, required this.service, required this.release, required this.onOtherKey, this.current = false});

  final AppUpdateService service;
  final AppRelease release;

  /// নামানো ফাইলটি অন্য চাবির, তাই এই অ্যাপের উপর বসবে না
  final VoidCallback onOtherKey;

  /// ফোনে এই সংস্করণই আছে; চাইলে আবার ইন্সটল করা যায়
  final bool current;

  @override
  State<AppUpdatePanel> createState() => _AppUpdatePanelState();
}

class _AppUpdatePanelState extends State<AppUpdatePanel> with WidgetsBindingObserver {
  AppUpdateService get _service => widget.service;
  late AppRelease _release = widget.release;
  _Step _step = _Step.ready;
  double _progress = 0;
  String? _apk;
  String _reason = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (_step == _Step.needsPermission) {
      _continueAfterPermission();
    } else if (_step == _Step.opened) {
      // ইন্সটল হলে Android এই অ্যাপ বন্ধ করে দেয়। এখানে ফিরে আসা মানে ইন্সটল হয়নি।
      _set(_Step.notInstalled);
    }
  }

  Future<void> _continueAfterPermission() async {
    try {
      if (await _service.canInstall()) await _install();
    } catch (_) {
      _set(_Step.failed);
    }
  }

  Future<void> _start({bool again = false}) async {
    setState(() {
      _step = _Step.downloading;
      _progress = 0;
      _reason = '';
    });
    try {
      // এর মধ্যে আরও নতুন বিল্ড এলে আগের ফাইল মুছে যায়, তাই তথ্য আবার দেখা হয়
      _release = await _service.requiredUpdate() ?? _release;
      _apk = await _service.download(_release, (p) {
        if (mounted) setState(() => _progress = p);
      }, again: again);
      switch (await _service.check(_apk!)) {
        case ApkCheck.ok:
          await _install();
        case ApkCheck.broken:
          await File(_apk!).delete();
          _set(_Step.failed);
        case ApkCheck.otherKey:
          if (mounted) widget.onOtherKey();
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
      _set(_Step.opened);
      await _service.install(_apk!);
    } catch (_) {
      _set(_Step.failed);
    }
  }

  Future<void> _installAnotherWay() async {
    setState(() {
      _step = _Step.downloading;
      _progress = 1;
    });
    try {
      _reason = await _service.installWithReason(_apk!);
    } catch (e) {
      _reason = '$e';
    }
    _set(_Step.notInstalled);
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
    final mb = banglaDigits((_release.size / 1048576).toStringAsFixed(0));
    final text = switch (_step) {
      _Step.ready || _Step.opened => widget.current
          ? 'আপনার ফোনে সর্বশেষ সংস্করণই আছে। কোনো সমস্যা হলে আবার নামিয়ে ইন্সটল করতে পারেন।'
          : 'অ্যাপের নতুন সংস্করণ এসেছে। চালিয়ে যেতে আপডেট করে নিন।',
      _Step.downloading => _progress < 1 ? 'নতুন সংস্করণ নামছে, একটু অপেক্ষা করুন।' : 'ইন্সটল হচ্ছে, একটু অপেক্ষা করুন।',
      _Step.needsPermission => 'একবার অনুমতি দিতে হবে: পরের পাতায় “এই উৎস থেকে অনুমতি দিন” চালু করে ফিরে আসুন।',
      _Step.failed => 'আপডেট করা গেল না। ইন্টারনেট দেখে আবার চেষ্টা করুন, অথবা ব্রাউজার দিয়ে নামিয়ে নিন।',
      _Step.notInstalled => _reason.isEmpty ? 'ইন্সটল শেষ হয়নি। নিচের বোতামে অন্যভাবে চেষ্টা করুন, না হলে কারণ দেখা যাবে।' : _reason,
    };
    final stuck = _step == _Step.failed || _step == _Step.notInstalled;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(borderRadius: BorderRadius.circular(24), child: Image.asset('assets/images/icon.png', width: 96, height: 96)),
        const SizedBox(height: 24),
        Text(
          _step == _Step.notInstalled ? 'ইন্সটল হয়নি' : widget.current ? 'অ্যাপ হালনাগাদ আছে' : 'আপডেট করুন',
          textAlign: TextAlign.center,
          style: const TextStyle(color: RbcColors.surface, fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Text(text, textAlign: TextAlign.center, style: const TextStyle(color: RbcColors.surface, fontSize: 16, height: 1.5)),
        const SizedBox(height: 8),
        Text(
          'সংস্করণ ${banglaDigits(_release.versionName)} (${banglaDigits('${_release.versionCode}')}) • $mb এমবি',
          textAlign: TextAlign.center,
          style: TextStyle(color: RbcColors.surface.withValues(alpha: .7)),
        ),
        const SizedBox(height: 28),
        if (_step == _Step.downloading) ...[
          LinearProgressIndicator(
            value: _progress < 1 ? _progress : null,
            minHeight: 8,
            borderRadius: BorderRadius.circular(8),
            color: RbcColors.accent,
            backgroundColor: RbcColors.surface.withValues(alpha: .2),
          ),
          const SizedBox(height: 10),
          if (_progress < 1) Text('${banglaDigits((_progress * 100).toStringAsFixed(0))}%', style: const TextStyle(color: RbcColors.surface)),
        ] else
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: RbcColors.accent,
              foregroundColor: RbcColors.primary,
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: switch (_step) {
              _Step.needsPermission => _openPermission,
              _Step.notInstalled => _installAnotherWay,
              _ => _start,
            },
            child: Text(
              switch (_step) {
                _Step.needsPermission => 'অনুমতি দিন',
                _Step.failed => 'আবার চেষ্টা করুন',
                _Step.notInstalled => 'অন্যভাবে ইন্সটল করুন',
                _ => widget.current ? 'আবার ইন্সটল করুন' : 'এখনই আপডেট করুন',
              },
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
        if (_step == _Step.notInstalled) _link('ফাইলটি আবার নামান', () => _start(again: true)),
        if (stuck || (widget.current && _step == _Step.ready))
          _link('ব্রাউজার দিয়ে নামান', () => unawaited(launchUrl(Uri.parse(_release.url), mode: LaunchMode.externalApplication))),
      ],
    );
  }

  Widget _link(String text, VoidCallback onTap) => TextButton(
        style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: onTap,
        child: Text(text, style: const TextStyle(color: RbcColors.surface, fontSize: 16)),
      );
}
