import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/update/app_update_panel.dart';
import 'package:rbc_flutter_professional/features/update/app_update_service.dart';

/// পুরো অ্যাপের উপরে বসে। নতুন বিল্ড এলে আপডেট না করা পর্যন্ত অ্যাপ ঢেকে রাখে।
/// MaterialApp(builder: (context, child) => AppUpdateGate(child: child!))
class AppUpdateGate extends StatefulWidget {
  const AppUpdateGate({super.key, required this.child, this.service});

  final Widget child;
  final AppUpdateService? service;

  @override
  State<AppUpdateGate> createState() => _AppUpdateGateState();
}

class _AppUpdateGateState extends State<AppUpdateGate> with WidgetsBindingObserver {
  static const _recheckAfter = Duration(minutes: 15);
  static const _retryAfter = Duration(seconds: 20);

  late final AppUpdateService _service = widget.service ?? AppUpdateService();
  AppRelease? _release;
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
    if (state != AppLifecycleState.resumed || _release != null) return;
    if (DateTime.now().difference(_checkedAt ?? DateTime(0)) > _recheckAfter) _check();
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
        if (release != null)
          Material(
            color: RbcColors.primary,
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(28),
                  child: AppUpdatePanel(
                    service: _service,
                    release: release,
                    // এই ফাইল এই অ্যাপের উপর বসবে না। মানুষকে আটকে না রেখে অ্যাপ খুলে দেওয়া হয়।
                    onOtherKey: () => setState(() {
                      _blockedByKey = true;
                      _release = null;
                    }),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
