import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/panjika/content.dart';
import 'package:rbc_flutter_professional/features/panjika/day.dart';
import 'package:rbc_flutter_professional/features/panjika/kit.dart';
import 'package:url_launcher/url_launcher.dart';

/// পঞ্জিকার হোম: আইকন, সামনে যা আছে, হিসাবের ব্যাখ্যা
class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final a = Pan.of(context), go = Pan.at(context).go, soon = a.soon;
    Widget title(String t) => Padding(padding: po(b: 8), child: K(t, s: 19, c: P.brand));
    Widget cream(Widget child, {EdgeInsets? p}) => box(child, bg: P.cream, r: 10, p: p ?? pd(12, 10));
    return ListView(
      padding: po(l: 12, r: 12, t: 16, b: 24),
      children: [
        card(
          vs([
            for (var i = 0; i < homeItems.length; i += 4)
              hs([
                for (final (t, n) in homeItems.sublist(i, i + 4))
                  ex(Tap(
                    label: n,
                    onTap: () => go(t),
                    child: Column(children: [
                      box(Center(child: PIcon(t, size: 26)), w: 52, h: 52, r: 16, bg: const Color(0xFFF6ECE8)),
                      gapH(7),
                      K(n, s: 12.5, lh: 15.6, c: const Color(0xFF3F3A36), align: TextAlign.center, max: 1),
                    ]),
                  )),
              ], gap: 4, x: top),
          ], gap: 20),
          p: po(l: 6, r: 6, t: 20, b: 18),
        ),
        gapH(20),
        sub('আসন্ন', p: po(l: 2, b: 10, t: 4)),
        card(vs([for (final (i, x) in soon.indexed) EventRow(x, plain: true, line: i > 0)]), r: 14),
        gapH(22),
        card(
          vs([
            title('আমাদের হিসাব যেভাবে হয়'),
            cream(K(a.howToday, s: 15, lh: 24, c: P.creamInk, boldC: P.brand)),
            gapH(12),
            for (final (q, t) in howCalc)
              box(
                vs([
                  K(q),
                  gapH(2),
                  K(t, s: 14.5, lh: 23.9, c: P.muted),
                  if (q.startsWith('কোথাও')) Padding(padding: po(t: 4), child: link('সেটিংস খুলুন ›', () => go('settings'))),
                ], x: left),
                border: topLine(P.line),
                p: pd(0, 10),
              ),
          ]),
          p: po(l: 18, r: 18, t: 18, b: 8),
        ),
        gapH(22),
        card(
          vs([
            title('দিনক্ষণে যা যা পাবেন'),
            cream(const K(featIntro, s: 15, lh: 24, c: P.creamInk)),
            gapH(12),
            vs([for (final (t, d) in features) cream(vs([K(t, s: 15, c: P.brand), K(d, s: 14.5, c: P.creamInk)]), p: pd(12, 9))], gap: 8),
            gapH(14),
            title('প্রায়ই জিজ্ঞাসিত প্রশ্ন'),
            for (final (q, t) in questions) _Faq(q, t),
          ]),
          p: po(l: 18, r: 18, t: 18, b: 8),
        ),
        gapH(22),
        const Maker(),
      ],
    );
  }
}

class _Faq extends StatefulWidget {
  const _Faq(this.q, this.a);

  final String q, a;

  @override
  State<_Faq> createState() => _FaqState();
}

class _FaqState extends State<_Faq> {
  bool open = false;

  @override
  Widget build(BuildContext context) => box(
        vs([
          Tap(
            onTap: () => setState(() => open = !open),
            child: hs([
              AnimatedRotation(turns: open ? .25 : 0, duration: const Duration(milliseconds: 150), child: const Icon(Icons.arrow_right, size: 20, color: P.creamInk)),
              ex(K(widget.q, c: P.creamInk)),
            ], gap: 2, x: top),
          ),
          if (open) Padding(padding: po(t: 6, b: 2), child: K(widget.a, lh: 24.8)),
        ]),
        border: topLine(P.line),
        p: pd(2, 9),
      );
}

/// যিনি বানিয়েছেন
class Maker extends StatelessWidget {
  const Maker({super.key});

  @override
  Widget build(BuildContext context) {
    Widget row(String icon, String label, String text, String url) => Tap(
          label: '$label: $text',
          onTap: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
          child: box(
            hs([
              PIcon(icon, size: 20, stroke: 1.7),
              ex(vs([K(label, s: 11.5, lh: 15.5, c: P.muted), K(text, s: 14, lh: 18.9)])),
              const PIcon('ext', size: 16, c: P.faint, stroke: 1.7),
            ], gap: 12),
            border: topLine(P.line),
            p: pd(16, 11),
          ),
        );
    return vs([
      Padding(padding: pd(6), child: const K('তৈরি করেছেন', s: 12.5, c: P.muted)),
      card(
        vs([
          box(
            hs([
              box(
                const Center(child: K('SD', s: 17, lh: 17, c: Colors.white, track: .5)),
                w: 50,
                h: 50,
                r: 25,
                bg: P.brand,
                shadow: const [BoxShadow(color: Color(0xFFECD9D5), spreadRadius: 4), BoxShadow(color: Colors.white, spreadRadius: 3)],
              ),
              ex(vs([const K('Subroto Das', s: 17, lh: 22.1), const K('সফটওয়্যার ইঞ্জিনিয়ার', s: 13.5, lh: 18.2, c: P.brand)])),
            ], gap: 13),
            grad: const LinearGradient(colors: [Color(0xFFFBF6F4), Colors.white]),
            p: pa(16),
          ),
          row('web', 'ওয়েবসাইট', 'subromart.com', 'https://subromart.com'),
          row('chat', 'হোয়াটসঅ্যাপ', '+880 1521-409155', 'https://wa.me/8801521409155'),
          row('mail', 'ইমেইল', 'subroto23das@gmail.com', 'mailto:subroto23das@gmail.com'),
        ]),
        r: 14,
      ),
      Padding(padding: po(l: 12, r: 12, t: 4), child: K('© ${bnNum(DateTime.now().year)} দিনক্ষণ · সর্বস্বত্ব সংরক্ষিত', s: 12, c: P.faint)),
    ], gap: 8);
  }
}
