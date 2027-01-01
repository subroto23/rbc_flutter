import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';

/*
 * আয়োজনের সাধারণ অংশ: তহবিলের "আয়োজন" ট্যাব ও খোলা "কর্মসূচি" পাতা দুটোতেই লাগে।
 */

/// (key, নাম, আইকন, "যোগ" বোতামের লেখা)
const planSections = [
  ('today', 'আজ', 'clock', ''),
  ('program', 'কর্মসূচি', 'calendar', 'কর্মসূচি যোগ'),
  ('duty', 'দায়িত্ব ও পালা', 'shield', 'দায়িত্ব দিন'),
  ('task', 'কাজ', 'check', 'কাজ যোগ'),
  ('gift', 'দান সামগ্রী', 'heart', 'দান লিখুন'),
  ('seva', 'সেবা ও আপ্যায়ন', 'users', 'সেবা লিখুন'),
  ('mandap', 'মণ্ডপে দান', 'home', 'দান লিখুন'),
  ('borrow', 'ধার আনা', 'store', 'ধার লিখুন'),
];

/// অবস্থা: (key, নাম, রং)
typedef PlanStatus = (String, String, String);
const _status = <String, List<PlanStatus>>{
  'task': [('todo', 'বাকি', 'slate'), ('doing', 'চলছে', 'amber'), ('done', 'সম্পন্ন', 'emerald')],
  'borrow': [('out', 'ফেরত বাকি', 'amber'), ('returned', 'ফেরত দেওয়া হয়েছে', 'emerald')],
  '': [('planned', 'হবে', 'sky'), ('done', 'সম্পন্ন', 'emerald')],
};
List<PlanStatus> planStatuses(Object? type) => _status[type] ?? _status['']!;
PlanStatus planStatusOf(J r) {
  final all = planStatuses(r['type']);
  return all.where((s) => s.$1 == r['status']).firstOrNull ?? all.first;
}

Widget statusBadge(J r) {
  if (truthy(r['cancelled'])) return badge('বাতিল', bg: tint('rose'), c: tone('rose', 700, 300), w: 400);
  final (_, label, hue) = planStatusOf(r);
  return badge(
    label,
    bg: hue == 'slate' ? dl(tw('slate', 100), tw('slate', 500, .15)) : tint(hue, 100, .15),
    c: hue == 'slate' ? dl(tw('slate', 700), tw('slate', 300)) : tone(hue, 800, 200),
  );
}

/// '18:30' → "সন্ধ্যা ৬:৩০"
String dayTime(Object? t) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(str(t));
  if (m == null) return '';
  final h = int.parse(m[1]!);
  final part = h < 4 ? 'রাত' : h < 12 ? 'সকাল' : h < 16 ? 'দুপুর' : h < 18 ? 'বিকেল' : h < 20 ? 'সন্ধ্যা' : 'রাত';
  return '$part ${bnDigits((h + 11) % 12 + 1)}:${bnDigits(m[2])}';
}

String timeRange(J r) => joinParts([dayTime(r['from']), dayTime(r['to'])], ' – ');
String planQty(Object? q, Object? unit) => q != null && q != '' ? '${bn(q)} ${str(unit)}'.trim() : '';
List<String> peopleOf(J r) => r['people'] is List ? [for (final p in r['people'] as List) '$p'] : const [];

const _faces = ['rose', 'amber', 'emerald', 'sky', 'violet', 'fuchsia', 'teal', 'orange'];
Color faceColor(String name) => tw(_faces[name.codeUnits.fold(0, (a, c) => a + c) % _faces.length], 500);

/// নামের চিপ
Widget peopleChips(List<String> names, {bool big = false}) => names.isEmpty
    ? const SizedBox.shrink()
    : wr([
        for (final n in names)
          box(
            hs([
              box(Center(child: T(firstLetterOf(n), s: 11, lh: 14, w: 700, c: Colors.white)), w: 20, h: 20, r: 99, bg: faceColor(n)),
              fx(T(n, s: big ? 14 : 12.5)),
            ], gap: 6, min: true),
            bg: C.lineA(.45),
            r: 99,
            p: po(l: 2, r: 10, t: 2, b: 2),
          ),
      ], gap: 6);

/// অনুষ্ঠান শুরুর কাউন্টডাউন; চলাকালীন পরের কর্মসূচি, শেষ হলে সমাপ্তি
class PlanCountdown extends StatelessWidget {
  const PlanCountdown({super.key, required this.event, required this.items, required this.today});

  final J event;
  final List<J> items;
  final String today;

  @override
  Widget build(BuildContext context) => StreamBuilder(stream: Stream<void>.periodic(const Duration(seconds: 1)), builder: (_, __) => _card());

  static String _day(Object? v) => str(v).length >= 10 ? str(v).substring(0, 10) : '';

  Widget _card() {
    final now = uiNow().toUtc(), local = dhaka(now);
    final stamp = '${isoDay(local)}T${'${local.hour}'.padLeft(2, '0')}:${'${local.minute}'.padLeft(2, '0')}';
    String at(J r) => '${r['date']}T${truthy(r['from']) ? r['from'] : '00:00'}';
    final next = ([for (final r in items) if (r['type'] == 'program' && truthy(r['date']) && at(r).compareTo(stamp) >= 0) r]..sort((a, b) => at(a).compareTo(at(b)))).firstOrNull;
    final start = _day(event['startDate']), last = _day(event['endDate']), end = last.isEmpty ? start : last;
    final before = start.isNotEmpty && today.compareTo(start) < 0;
    final target = before
        ? DateTime.parse('${start}T06:00:00+06:00')
        : next == null
            ? null
            : DateTime.tryParse('${next['date']}T${truthy(next['from']) ? next['from'] : '06:00'}:00+06:00');
    final left = target == null ? Duration.zero : target.toUtc().difference(now);
    final running = start.isNotEmpty && !before && today.compareTo(end) <= 0, over = end.isNotEmpty && today.compareTo(end) > 0;
    final when = joinParts([if (start.isNotEmpty) '${dateBn(start, Df.dML)}${end != start ? ' – ${dateBn(end, Df.dML)}' : ''}', event['place']]);
    return box(
      vs([
        Padding(
          padding: po(l: 16, r: 16, t: 14),
          child: hs([
            iconBox('lamp', size: 40, icon_: 20, bg: C.brandA(.1), c: C.brand),
            ex(vs([T(str(event['title']), w: 700, max: 1), T(when.isEmpty ? 'তারিখ দেওয়া হয়নি' : when, s: 12, c: C.muted, max: 1)])),
            if (running) badge('চলছে', bg: tint('emerald'), c: tone('emerald', 700, 300)),
            if (over) badge('শেষ', bg: dl(tw('slate', 100), tw('slate', 500, .15)), c: dl(tw('slate', 600), tw('slate', 300))),
          ], gap: 12),
        ),
        if (left > Duration.zero)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: vs([
              T(before ? 'অনুষ্ঠান শুরু হতে বাকি' : 'পরের কর্মসূচি: ${next!['title']} (${timeRange(next).isEmpty ? dateBn(next['date']) : timeRange(next)})', s: 12, lh: 20.4, c: C.muted),
              gapH(6),
              grid([
                for (final (v, l) in [(left.inDays, 'দিন'), (left.inHours % 24, 'ঘণ্টা'), (left.inMinutes % 60, 'মিনিট'), (left.inSeconds % 60, 'সেকেন্ড')])
                  box(
                    vs([T(bnDigits('$v'.padLeft(2, '0')), s: 20, w: 700, align: TextAlign.center), T(l, s: 11, c: C.muted, align: TextAlign.center)]),
                    bg: C.lineA(.4),
                    r: 12,
                    p: pd(0, 8),
                  ),
              ], cols: 4),
            ]),
          )
        else
          gapH(14),
      ]),
      bg: C.surface,
      bd: C.line,
      r: 16,
      clip: true,
    );
  }
}
