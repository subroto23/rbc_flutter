import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/config/app_config.dart';
import 'package:rbc_flutter_professional/core/config/site_links.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/services/calendar_service.dart';
import 'package:rbc_flutter_professional/features/festival/festival_api.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/home/day/day_theme.dart';
import 'package:rbc_flutter_professional/features/panjika/engine.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:rbc_flutter_professional/features/site/web_bits.dart';
import 'package:rbc_flutter_professional/features/suchi/suchi_page.dart';

/// পঞ্জিকার একটি পার্বণ: দিন, বঙ্গাব্দ, কত দিন পর
typedef Festival = ({PDay day, int by, PEvent event, int after});

const _kinds = {
  'puja': ('পূজা', Color(0xFF9F1D1D), Color(0xFFFBE9E7)),
  'special': ('পার্বণ', Color(0xFF8A4B00), Color(0xFFFFF1E0)),
  'ekadashi': ('একাদশী', Color(0xFF1D6B3A), Color(0xFFE6F3EA)),
  'purnima': ('পূর্ণিমা', Color(0xFF8A5A00), Color(0xFFFFF3D6)),
  'amavasya': ('অমাবস্যা', Color(0xFF333333), Color(0xFFECECEC)),
  'grahan': ('গ্রহণ', Color(0xFF5B2A9E), Color(0xFFEFE7FB)),
};

/// [today] থেকে এক বছরের পূজা-পার্বণ, দিনক্ষণ পঞ্জিকা অনুযায়ী
List<Festival> festivalsFrom(DateTime today, {int days = 365}) {
  final first = today.year * 10000 + today.month * 100 + today.day, by = today.year - 594;
  var after = -1;
  return [
    for (final y in [by, by + 1, by + 2])
      for (final x in clubPanjika.year(y))
        if (x.key >= first && ++after < days)
          for (final e in x.ev)
            if (_kinds.containsKey(e.kind)) (day: x, by: y, event: e, after: after),
  ];
}

String _when(int days) => days <= 0 ? 'আজ' : days == 1 ? 'আগামীকাল' : '${bn(days)} দিন পর';

/// উৎসবের তালিকা: উপরে পরেরটি, তারপর ক্লাবের অনুষ্ঠান মাস ধরে, নিচে পঞ্জিকার পূজা-পার্বণ
class UpcomingPage extends StatefulWidget {
  const UpcomingPage({super.key});

  @override
  State<UpcomingPage> createState() => _UpcomingPageState();
}

class _UpcomingPageState extends State<UpcomingPage> {
  late final DateTime _today = DateTime.parse(todayIso());
  late final List<Festival> _festivals = festivalsFrom(_today);
  final _added = <String>{};
  List<J>? _events;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final today = todayIso(), list = [for (final e in maps(await FestivalApi(ApiClient.instance).events())) if (str(e['date']).length >= 10 && str(e['date']).substring(0, 10).compareTo(today) >= 0) e];
      list.sort((a, b) => str(a['date']).compareTo(str(b['date'])));
      if (mounted) {
        setState(() {
          _events = list;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  DateTime _date(J e) => DateTime.parse(str(e['date']).substring(0, 10));
  int _days(DateTime d) => DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(_today.year, _today.month, _today.day)).inDays;

  Future<void> _add(String title, String about, DateTime date) async {
    final r = await CalendarService().add(CalendarEntry(title: title, description: about, date: date, allDay: true));
    if (!mounted) return;
    if (r == CalendarAdd.failed) return notifyError('ক্যালেন্ডারে যোগ করা যায়নি');
    if (r == CalendarAdd.saved) notifySuccess('ক্যালেন্ডারে যোগ হয়েছে');
    setState(() => _added.add('$title$date'));
  }

  Widget _calendar(String title, String about, DateTime date, {bool big = false}) {
    final done = _added.contains('$title$date');
    return Tap(
      label: done ? 'ক্যালেন্ডারে আছে' : 'ক্যালেন্ডারে যোগ করুন',
      onTap: done ? null : () => _add(title, about, date),
      child: box(Center(child: Ic(done ? 'check' : 'calendar', size: 18, c: done ? C.success : big ? const Color(0xFF2A2185) : C.brand)), w: 40, h: 40, r: 12, bg: big ? Colors.white : done ? C.success.withValues(alpha: .12) : C.brandA(.1)),
    );
  }

  static Widget _tile(String day, String month, {bool big = false}) => box(
        Center(
          child: vs([
            T(day, s: big ? 36 : 24, lh: big ? 42 : 28, w: 700, c: big ? Colors.white : C.brand, align: TextAlign.center),
            T(month, s: big ? 14 : 12, c: big ? Colors.white : C.brand, align: TextAlign.center, max: 1),
          ]),
        ),
        w: big ? 88 : 64,
        h: big ? 88 : 64,
        r: 16,
        bg: big ? Colors.white.withValues(alpha: .15) : C.brandA(.1),
        bd: big ? Colors.white.withValues(alpha: .25) : null,
      );

  static Widget _group(String title, int count, List<Widget> cards) => Padding(
        padding: po(b: 32),
        child: vs([
          hs([Ic('calendar', size: 18, c: C.brand), T(title, s: 18, w: 700), ex(box(null, h: 1, bg: C.line)), chip('${bn(count)}টি', 'muted')], gap: 12),
          gapH(16),
          vs(cards, gap: 12),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final events = _events, next = events?.firstOrNull, months = <String, List<J>>{}, bangla = <String, List<Festival>>{};
    for (final e in (events ?? const <J>[]).skip(1)) {
      final d = _date(e);
      (months['${gMonths[d.month - 1]} ${bnDigits('${d.year}')}'] ??= []).add(e);
    }
    for (final f in _festivals) {
      (bangla['${bMonths[f.day.bm]} ${bnDigits('${f.by}')}'] ??= []).add(f);
    }
    return WebScreen(title: 'উৎসব', subtitle: AppConfig.appName, onRefresh: _load, children: [
      SuchiHero(
        vs([
          const T('উৎসবের তালিকা', s: 28, lh: 36, w: 700, c: Colors.white),
          gapH(8),
          T('${events == null ? '' : 'ক্লাবের অনুষ্ঠান ${bn(events.length)}টি, '}পঞ্জিকা অনুযায়ী পূজা-পার্বণ ${bn(_festivals.length)}টি', s: 15, c: Colors.white.withValues(alpha: .75)),
          if (next != null) ...[gapH(24), _next(next)],
        ]),
        p: pd(20, 28),
      ),
      gapH(28),
      if (events == null && _error != null)
        Padding(padding: po(b: 28), child: loadFailed(_error!, () {
          setState(() => _error = null);
          _load();
        }))
      else if (events == null)
        Padding(padding: po(b: 28), child: const Skel(h: 96, r: 16))
      else if (events.isEmpty)
        Padding(
          padding: po(b: 28),
          child: panel(vs([
            const T('ক্লাবের কোনো আসন্ন উৎসব যুক্ত হয়নি।', s: 15, w: 600),
            T('নিচে পঞ্জিকা অনুযায়ী পূজা-পার্বণ দেখুন।', s: 14, c: C.muted),
          ]), p: pa(16)),
        ),
      for (final MapEntry(:key, :value) in months.entries) _group(key, value.length, [for (final e in value) _club(e)]),
      hs([ex(const SizedBox()), Btn.soft('পুরো পঞ্জিকা দেখুন', onTap: () => openLink(context, SiteLinks.panjika.path))]),
      gapH(16),
      for (final MapEntry(:key, :value) in bangla.entries) _group(key, value.length, [for (final f in value) _festival(f)]),
    ]);
  }

  Widget _next(J e) {
    final d = _date(e), left = _days(d);
    return box(
      vs([
        hs([
          _tile(bn(d.day), gMonths[d.month - 1], big: true),
          ex(vs([
            box(const T('পরবর্তী উৎসব', s: 12, w: 700, c: Color(0xFF3A2304)), bg: const Color(0xFFF2B134), r: 99, p: pd(12, 4)),
            gapH(8),
            T(str(e['title']), s: 21, lh: 29, w: 700, c: Colors.white),
            if (truthy(e['subtitle'])) T(str(e['subtitle']), s: 14, c: Colors.white.withValues(alpha: .75)),
          ], x: top)),
        ], gap: 16, x: top),
        gapH(16),
        hs([
          ex(box(T(left <= 0 ? 'আজ' : left == 1 ? 'আগামীকাল' : '${bn(left)} দিন বাকি', s: 18, w: 700, c: const Color(0xFF2A2185), align: TextAlign.center), bg: Colors.white, r: 14, p: pd(16, 10))),
          _calendar(str(e['title']), str(e['subtitle']), d, big: true),
        ], gap: 10),
      ]),
      bg: Colors.white.withValues(alpha: .1),
      bd: Colors.white.withValues(alpha: .15),
      r: 24,
      p: pa(16),
    );
  }

  Widget _card(Widget tile, List<Widget> body, Widget action) => panel(hs([tile, ex(vs(body, x: left)), action], gap: 12), p: pa(14));

  Widget _club(J e) {
    final d = _date(e), left = _days(d);
    return _card(_tile(bn(d.day), gMonths[d.month - 1]), [
      T(str(e['title']), s: 16, w: 700),
      if (truthy(e['subtitle'])) T(str(e['subtitle']), s: 14, c: C.muted),
      gapH(8),
      chip(_when(left), left <= 7 ? 'accent' : 'muted'),
    ], _calendar(str(e['title']), str(e['subtitle']), d));
  }

  Widget _festival(Festival f) {
    final (name, c, bg) = _kinds[f.event.kind]!;
    final x = f.day, about = '${tithiName(x.ti)}, ${paksha(x.ti)}';
    return _card(_tile(bn(x.bd), bMonths[x.bm]), [
      T(f.event.name, s: 16, lh: 23, w: 700),
      T('${weekDays[x.wd]}, ${bn(x.d)} ${gMonths[x.m - 1]} · $about', s: 14, c: C.muted),
      gapH(8),
      wr([box(T(name, s: 12, w: 600, c: c), bg: bg, r: 99, p: pd(8, 3)), chip(_when(f.after), f.after <= 7 ? 'accent' : 'muted')], gap: 6),
    ], _calendar(f.event.name, about, DateTime(x.y, x.m, x.d)));
  }
}
