import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/ui/feedback.dart';
import 'package:url_launcher/url_launcher.dart';

export 'package:rbc_flutter_professional/ui/bars.dart';

Future<void> openOutside(String url) async {
  try {
    if (await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) return;
  } on PlatformException {
    // নিচে জানানো হয়
  }
  notifyError('লিংকটি খোলা যায়নি');
}

/// ওয়েবের মতো দেখতে পাতার খাঁচা: রং ও লেখার মাপ।
class WebFrame extends StatelessWidget {
  const WebFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: RbcColors.deep, systemNavigationBarIconBrightness: Brightness.light),
        child: MediaQuery.withClampedTextScaling(
          minScaleFactor: 1,
          maxScaleFactor: 1.25,
          child: Theme(
            data: ThemeData(
              brightness: C.dark ? Brightness.dark : Brightness.light,
              colorScheme: ColorScheme.fromSeed(seedColor: C.solid, primary: C.brand, brightness: C.dark ? Brightness.dark : Brightness.light),
              textSelectionTheme: TextSelectionThemeData(cursorColor: C.brand, selectionColor: C.brandA(.25), selectionHandleColor: C.brand),
              fontFamily: 'Inter',
              fontFamilyFallback: const ['Kalpurush'],
            ),
            child: DefaultTextStyle(
              style: ts(17),
              child: Builder(
                builder: (context) => Scaffold(
                  backgroundColor: C.surface2,
                  resizeToAvoidBottomInset: false,
                  body: child,
                ),
              ),
            ),
          ),
        ),
      );
}

/// অ্যাপের চিহ্ন: ক্লাবের লোগো
class AppMark extends StatelessWidget {
  const AppMark({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.asset('assets/images/fund_icon.png', width: size, height: size, fit: BoxFit.cover));
}

/// হোয়াটসঅ্যাপ গ্রুপে যোগ দেওয়ার কার্ড
class WhatsAppJoin extends StatelessWidget {
  const WhatsAppJoin({super.key});

  @override
  Widget build(BuildContext context) => Tap(
        onTap: () => openOutside(whatsAppGroupUrl),
        child: box(
          Stack(
            children: [
              const Positioned(right: 64, bottom: -32, child: WhatsAppMark(size: 120, c: Color(0x0FFFFFFF))),
              Padding(
                padding: pd(16, 14),
                child: hs([
                  box(const Center(child: WhatsAppMark(size: 28, c: Colors.white)), w: 48, h: 48, r: 16, bg: const Color(0xFF25D366), shadow: shadowSm),
                  ex(vs([
                    const T('আমাদের হোয়াটসঅ্যাপ গ্রুপ', s: 15.5, lh: 21.3, w: 700, c: Colors.white),
                    const T('এক চাপেই যোগ দিন, সব খবর পান', s: 12.5, lh: 17.2, c: Color(0xD9FFFFFF)),
                  ])),
                  box(const T('যোগ দিন', s: 13.5, w: 700, c: Color(0xFF075E54)), bg: Colors.white, r: 99, p: pd(16, 8)),
                ], gap: 12),
              ),
            ],
          ),
          r: 16,
          clip: true,
          grad: const LinearGradient(colors: [Color(0xFF075E54), Color(0xFF0F7A6D)]),
          shadow: shadowSm,
        ),
      );
}

/// তিন ভাগের অঙ্কের সারি
Widget statRow(List<(String, String, Color)> cells) => dividedX([
      for (final (l, v, dot) in cells)
        Padding(
          padding: pd(12, 10),
          child: vs([
            hs([box(null, w: 6, h: 6, r: 6, bg: dot), ex(T(l, s: 11, c: C.muted, max: 1))], gap: 6),
            T(v, s: 15, w: 700, max: 1),
          ]),
        ),
    ]);
