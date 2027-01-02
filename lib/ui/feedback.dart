import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/services/rbc_firebase_notification_service.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:rbc_flutter_professional/ui/controls.dart';
import 'package:rbc_flutter_professional/ui/layout.dart';

/// ব্যবহারকারীকে দেখানোর মতো ভুলের লেখা।
class UiError implements Exception {
  const UiError(this.message);
  final String message;
  @override
  String toString() => message;
}

String errText(Object error) {
  if (error is UiError) return error.message;
  if (error is DioException) {
    final data = error.response?.data;
    final text = data is Map ? data['message'] : null;
    if (text is String && text.isNotEmpty) return text;
  }
  return ApiClient.messageFrom(error);
}

NavigatorState? get _nav => RbcFirebaseNotificationService.navigatorKey.currentState;

OverlayEntry? _toast;
Timer? _toastTimer;

void _closeToast() {
  _toastTimer?.cancel();
  _toast?.remove();
  _toast = null;
}

/// উপরে ছোট সবুজ বার্তা, নিজে থেকে মিলিয়ে যায়।
void notifySuccess(String title) {
  final overlay = _nav?.overlay;
  if (overlay == null) return;
  _closeToast();
  const shown = Duration(milliseconds: 2600);
  overlay.insert(
    _toast = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.paddingOf(context).top + 10,
        left: 10,
        right: 10,
        child: Align(
          alignment: Alignment.topRight,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Material(
              color: Colors.transparent,
              child: GestureDetector(
                onTap: _closeToast,
                child: box(
                  Stack(
                    children: [
                      Padding(
                        padding: pa(16),
                        child: hs([const SwalIcon('success', size: 32), ex(T(title, s: 16, w: 600))], gap: 14),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 1, end: 0),
                          duration: shown,
                          builder: (_, v, __) => FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: v,
                            child: Container(height: 4, color: C.dark ? C.brandA(.6) : const Color(0x4D000000)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  bg: C.surface,
                  bd: C.dark ? C.line : null,
                  r: 5,
                  clip: true,
                  shadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 14, offset: Offset(0, 4))],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  _toastTimer = Timer(shown, _closeToast);
}

Future<void> notifyError(Object error, [String? fallback]) async {
  final text = error is String ? error : errText(error);
  await _swal<void>(icon: 'error', title: 'সমস্যা হয়েছে', body: (_) => T(text.isEmpty ? fallback ?? 'কাজটি সম্পন্ন হয়নি, আবার চেষ্টা করুন' : text, s: 18, lh: 28, align: TextAlign.center), confirm: 'ঠিক আছে');
}

Future<bool> confirmAction({required String title, String? text, String confirmText = 'হ্যাঁ, নিশ্চিত', bool danger = true, Color? color}) async =>
    await _swal<bool>(
      icon: danger ? 'warning' : 'question',
      title: title,
      body: text == null || text.isEmpty ? null : (_) => T(text, s: 18, lh: 28, align: TextAlign.center),
      confirm: confirmText,
      cancel: 'বাতিল',
      confirmColor: color,
    ) ??
    false;

/// লগআউটের গোলাপি রং: অ্যাপের সব লগআউট বোতামে ও জিজ্ঞাসার ঘরে একই।
const logoutPink = Color(0xFFDB2777);

Future<bool> confirmLogout() => confirmAction(
      title: 'লগ আউট করবেন?',
      text: 'আবার ঢুকতে নতুন করে লগইন করতে হবে।',
      confirmText: 'হ্যাঁ, লগ আউট',
      danger: false,
      color: logoutPink,
    );

/// খুব বিপজ্জনক কাজের দ্বিতীয় ধাপ: নির্দিষ্ট শব্দ হুবহু লিখলে তবেই হয়।
Future<bool> confirmTyped({required String title, String? text, String word = 'delete', String confirmText = 'চিরতরে মুছুন'}) async {
  var typed = '';
  var wrong = false, copied = false;
  return await _swal<bool>(
        icon: 'warning',
        title: title,
        confirm: confirmText,
        cancel: 'বাতিল',
        confirmColor: const Color(0xFFDC2626),
        check: (redraw) {
          wrong = typed.trim().toLowerCase() != word;
          if (wrong) redraw();
          return !wrong;
        },
        body: (redraw) => vs([
          if (text != null) T(text, s: 18, lh: 28, align: TextAlign.center),
          TR([sp('নিশ্চিত হতে নিচে '), b('লিখুন'), sp(' অথবা কপি করে বসান:')], s: 18, lh: 28, align: TextAlign.center),
          hs([
            box(T(word, s: 18, w: 700, c: const Color(0xFFB91C1C), mono: true), bg: const Color(0xFFFDE8E8), r: 8, p: pd(12, 4)),
            Tap(
              onTap: () {
                Clipboard.setData(ClipboardData(text: word));
                copied = true;
                redraw();
              },
              child: box(T(copied ? 'কপি হয়েছে' : 'কপি', s: 13), bd: const Color(0xFFCCCCCC), r: 8, p: pd(10, 4)),
            ),
          ], gap: 8, m: MainAxisAlignment.center),
          Input(value: typed, hint: word, onChanged: (v) => typed = v),
          if (wrong) T('হুবহু “$word” লিখুন', s: 16, c: C.danger, align: TextAlign.center),
        ], gap: 10),
      ) ??
      false;
}

/// কারণ বা নাম লিখে নেওয়া; বাতিল করলে বা ফাঁকা থাকলে null।
Future<String?> promptText({required String title, String value = '', String hint = '', String confirmText = 'ঠিক আছে', int lines = 1}) async {
  var text = value;
  final ok = await _swal<bool>(
    title: title,
    confirm: confirmText,
    cancel: 'বাতিল',
    body: (_) => Input(value: text, hint: hint, autofocus: true, lines: lines, onChanged: (v) => text = v),
  );
  return ok == true && text.trim().isNotEmpty ? text.trim() : null;
}

Future<T2?> _swal<T2>({
  String? icon,
  required String title,
  Widget Function(VoidCallback redraw)? body,
  required String confirm,
  String? cancel,
  Color? confirmColor,
  bool Function(VoidCallback redraw)? check,
}) {
  final nav = _nav;
  if (nav == null) return Future.value();
  return nav.push<T2>(
    RawDialogRoute<T2>(
      barrierColor: const Color(0x66000000),
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (_, a, __, child) =>
          FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: .8, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)), child: child)),
      pageBuilder: (context, _, __) => SafeArea(
        child: Padding(
          padding: pa(10).add(EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom)) as EdgeInsets,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 512),
              child: Material(
                color: C.surface,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5), side: C.dark ? BorderSide(color: C.line) : BorderSide.none),
                child: StatefulBuilder(
                  builder: (context, setState) {
                    void redraw() => setState(() {});
                    return SingleChildScrollView(
                      padding: po(b: 20),
                      child: vs([
                        if (icon != null) Padding(padding: po(t: 40), child: Center(child: SwalIcon(icon, size: 80))),
                        Padding(padding: po(l: 16, r: 16, t: 20), child: T(title, s: 28, lh: 38, w: 600, align: TextAlign.center)),
                        if (body != null) Padding(padding: po(l: 26, r: 26, t: 16, b: 5), child: body(redraw)),
                        gapH(20),
                        wr([
                          if (cancel != null) _swalBtn(cancel, () => Navigator.pop(context, false is T2 ? false as T2 : null), bg: C.dark ? C.ink.withValues(alpha: .14) : const Color(0xFF6E7881), c: C.dark ? C.ink : Colors.white, r: 4),
                          _swalBtn(confirm, () {
                            if (check?.call(redraw) ?? true) Navigator.pop(context, true is T2 ? true as T2 : null);
                          }, bg: confirmColor ?? C.solid, c: Colors.white, r: 12.8),
                        ], gap: 10, m: WrapAlignment.center),
                      ]),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Widget _swalBtn(String text, VoidCallback onTap, {required Color bg, required Color c, required double r}) =>
    Tap(onTap: onTap, child: box(T(text, s: 16, w: 500, c: c), bg: bg, r: r, p: pd(17.6, 10)));

/// SweetAlert-এর গোল চিহ্ন
class SwalIcon extends StatelessWidget {
  const SwalIcon(this.kind, {super.key, this.size = 80});

  final String kind;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _SwalPainter(kind));
}

class _SwalPainter extends CustomPainter {
  _SwalPainter(this.kind);

  final String kind;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 80;
    canvas.scale(k);
    final color = switch (kind) { 'success' => const Color(0xFFA5DC86), 'error' => const Color(0xFFF27474), 'question' => const Color(0xFF87ADBD), _ => const Color(0xFFF8BB86) };
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = kind == 'success' ? color.withValues(alpha: .3) : color;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawCircle(const Offset(40, 40), 38, ring);
    if (kind == 'success') {
      canvas.drawPath(Path()..moveTo(19, 42)..lineTo(33, 56)..lineTo(61, 28), line);
    } else if (kind == 'error') {
      canvas
        ..drawLine(const Offset(25, 25), const Offset(55, 55), line)
        ..drawLine(const Offset(55, 25), const Offset(25, 55), line);
    } else {
      final text = TextPainter(text: TextSpan(text: kind == 'question' ? '?' : '!', style: TextStyle(fontFamily: 'Inter', fontSize: 60, color: color, height: 1)), textDirection: TextDirection.ltr)..layout();
      text.paint(canvas, Offset(40 - text.width / 2, 40 - math.max(text.height, 60) / 2));
    }
  }

  @override
  bool shouldRepaint(_SwalPainter old) => old.kind != kind;
}
