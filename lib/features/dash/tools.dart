import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart';
import 'package:rbc_flutter_professional/features/dash/pad.dart';
import 'package:rbc_flutter_professional/features/dash/payslip.dart';
import 'package:rbc_flutter_professional/features/news/rich_html.dart';
import 'package:rbc_flutter_professional/ui/html_editor.dart';

/*
 * অন্যান্য টুলস: নোটিশ ও প্যাড, সংরক্ষিত ডকুমেন্ট, পুরনো টুলস।
 */

/// আইডি → (নাম, পদবি, স্বাক্ষরের ছবি)
const _signers = {
  'monoj': ('মনোজ দাস', 'সাধারণ-সম্পাদক', 'sig-monoj'),
  'chandon': ('চন্দন দাস', 'সভাপতি', 'sig-chandon'),
  'subroto': ('সুব্রত দাস', 'প্রচার-সম্পাদক', 'sig-subroto'),
  'custom': ('', '', ''),
};

/// চাবি → (নাম, স্বাক্ষরকারী, লেখা)
const noticeTemplates = {
  'notice': (
    'নোটিশ',
    ['monoj', 'chandon'],
    '<h1 style="text-align:center"><u>নোটিশ</u></h1><p><b>বিষয়ঃ</b> এখানে নোটিশের বিষয় লিখুন।</p><p style="text-align:justify">এতদ্বারা রূপসী বাংলা ক্লাবের সাথে সংশ্লিষ্ট সকলের অবগতির জন্য জানানো যাচ্ছে যে, এখানে নোটিশের বিস্তারিত লিখুন।</p><p style="text-align:justify">উক্ত বিষয়ে সকলের সহযোগিতা একান্ত কাম্য।</p>',
  ),
  'condolence': (
    'শোকবার্তা',
    ['monoj', 'chandon'],
    '<h1 style="text-align:center"><u>শোকবার্তা</u></h1><p style="text-align:justify">রূপসী বাংলা ক্লাবের পক্ষ থেকে গভীর দুঃখের সাথে জানানো যাচ্ছে যে, <b>[নাম]</b> গত <b>[তারিখ]</b> পরলোকগমন করেছেন।</p><p style="text-align:justify">আমরা তাঁর বিদেহী আত্মার শান্তি কামনা করছি এবং শোকসন্তপ্ত পরিবারের প্রতি গভীর সমবেদনা জানাচ্ছি।</p>',
  ),
  'congrats': (
    'অভিনন্দন',
    ['monoj', 'chandon'],
    '<h1 style="text-align:center"><u>অভিনন্দন</u></h1><p style="text-align:justify"><b>[নাম]</b>-কে <b>[উপলক্ষ]</b> উপলক্ষে রূপসী বাংলা ক্লাবের পক্ষ থেকে আন্তরিক অভিনন্দন ও শুভেচ্ছা।</p><p style="text-align:justify">আমরা তাঁর উত্তরোত্তর সাফল্য ও মঙ্গল কামনা করছি।</p>',
  ),
  'invitation': (
    'নিমন্ত্রণ',
    ['monoj', 'chandon'],
    '<h1 style="text-align:center"><u>নিমন্ত্রণপত্র</u></h1><p>সুধী,</p><p style="text-align:justify">সবিনয় নিবেদন এই যে, আগামী <b>[তারিখ]</b>, <b>[বার]</b> রূপসী বাংলা ক্লাবের উদ্যোগে <b>[অনুষ্ঠানের নাম]</b> অনুষ্ঠিত হবে। উক্ত অনুষ্ঠানে আপনার সপরিবারে উপস্থিতি একান্তভাবে কামনা করছি।</p><table style="border-collapse:collapse;width:100%;margin:8px 0"><tbody><tr><td style="border:1px solid #9aa3b5;padding:6px 10px;background-color:#eef0fb;font-weight:bold;width:30%">অনুষ্ঠান</td><td style="border:1px solid #9aa3b5;padding:6px 10px">[অনুষ্ঠানের নাম]</td></tr><tr><td style="border:1px solid #9aa3b5;padding:6px 10px;background-color:#eef0fb;font-weight:bold">তারিখ ও সময়</td><td style="border:1px solid #9aa3b5;padding:6px 10px">[তারিখ], [সময়]</td></tr><tr><td style="border:1px solid #9aa3b5;padding:6px 10px;background-color:#eef0fb;font-weight:bold">স্থান</td><td style="border:1px solid #9aa3b5;padding:6px 10px">[স্থান], কাদিরদী, বোয়ালমারী, ফরিদপুর</td></tr></tbody></table><p style="text-align:justify">আপনার শুভাগমন আমাদের অনুষ্ঠানকে আরও প্রাণবন্ত ও সার্থক করে তুলবে।</p><p>নিবেদক,<br>রূপসী বাংলা ক্লাব পরিবার</p>',
  ),
  'received': (
    'নিমন্ত্রণ বার্তা',
    ['monoj', 'chandon'],
    '<h1 style="text-align:center"><u>নিমন্ত্রণ বার্তা</u></h1><p><b>বিষয়ঃ</b> [আয়োজকের নাম]-এর পক্ষ থেকে ক্লাবের প্রতি নিমন্ত্রণ।</p><p style="text-align:justify">রূপসী বাংলা ক্লাবের সাথে সংশ্লিষ্ট সকলের অবগতির জন্য জানানো যাচ্ছে যে, <b>[আয়োজকের নাম ও পরিচয়]</b> তাঁর/তাঁদের <b>[অনুষ্ঠানের নাম]</b> উপলক্ষে রূপসী বাংলা ক্লাবকে সাদরে নিমন্ত্রণ জানিয়েছেন। ক্লাবের পক্ষ থেকে এই নিমন্ত্রণ আপনাদের সকলের কাছে পৌঁছে দেওয়া হলো।</p><table style="border-collapse:collapse;width:100%;margin:8px 0"><tbody><tr><td style="border:1px solid #9aa3b5;padding:6px 10px;background-color:#eef0fb;font-weight:bold;width:30%">আয়োজক</td><td style="border:1px solid #9aa3b5;padding:6px 10px">[আয়োজকের নাম]</td></tr><tr><td style="border:1px solid #9aa3b5;padding:6px 10px;background-color:#eef0fb;font-weight:bold">অনুষ্ঠান</td><td style="border:1px solid #9aa3b5;padding:6px 10px">[অনুষ্ঠানের নাম]</td></tr><tr><td style="border:1px solid #9aa3b5;padding:6px 10px;background-color:#eef0fb;font-weight:bold">তারিখ ও সময়</td><td style="border:1px solid #9aa3b5;padding:6px 10px">[তারিখ], [বার], [সময়]</td></tr><tr><td style="border:1px solid #9aa3b5;padding:6px 10px;background-color:#eef0fb;font-weight:bold">স্থান</td><td style="border:1px solid #9aa3b5;padding:6px 10px">[স্থান]</td></tr></tbody></table><p style="text-align:justify">ক্লাবের সম্মান ও সম্প্রীতি রক্ষায় নির্ধারিত সময়ে সকলকে উক্ত অনুষ্ঠানে উপস্থিত থাকার জন্য বিশেষভাবে অনুরোধ করা হলো।</p>',
  ),
  'blank': (
    'ফাঁকা পাতা',
    [],
    '<p><br></p>',
  ),
};

const _layouts = {
  'auto': ('লেখা অনুযায়ী', 'লেখা কম হলে পাতা ছোট হয়, নিচে ফাঁকা থাকে না'),
  'full': ('A4, সাজানো', 'লেখা উপরে, স্বাক্ষর পাতার নিচে, মাঝে ক্লাবের জলছাপ লোগো'),
  'a4': ('পূর্ণ A4', 'পূর্ণ A4 পাতা, লেখা উপর থেকে শুরু'),
};

String _newNumber() => 'আরবিসি১৫/ক/${bn(math.Random().nextInt(1000000) + 1)}';

/// HTML থেকে শুধু লেখা
String htmlText(String html, [int max = 800]) {
  final t = html
      .replaceAll(RegExp(r'<(br|/p|/h\d|/li|/td|/tr)[^>]*>', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&amp;', '&')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return t.length > max ? t.substring(0, max) : t;
}

/// রেকর্ডের শিরোনাম: "বিষয়ঃ" লাইন, না থাকলে শুরুর কয়েকটি শব্দ
String noticeTitle(String html, String label) {
  final text = htmlText(html), subject = RegExp(r'বিষয়\s*[ঃ:]\s*([^।|\n]{3,90})').firstMatch(text)?.group(1)?.trim();
  if (truthy(subject)) return subject!;
  final open = (text.startsWith(label) ? text.substring(label.length) : text).trim().split(' ').take(8).join(' ');
  return open.isEmpty ? label : open;
}

/// নোটিশের কাগজ: লেখা ও নিচে স্বাক্ষর
class NoticePaper extends StatelessWidget {
  const NoticePaper({super.key, required this.number, required this.date, required this.html, required this.layout, required this.signers});

  final String number, date, html, layout;

  /// (নাম, পদবি, ছবি)
  final List<(String, String, String)> signers;

  static const _ink = Color(0xFF1C2233);
  // লেটারহেড, নং-তারিখ ও বাণী বাদে A4 পাতায় লেখার জায়গা
  static const _room = 826.0;

  Widget _sign((String, String, String) s) => SizedBox(
        width: 200,
        child: vs([
          SizedBox(height: 72, child: s.$3.isEmpty ? null : Align(alignment: Alignment.bottomCenter, child: Image.asset('assets/images/tools/${s.$3}.png', fit: BoxFit.contain))),
          Center(child: Container(margin: po(t: 4, b: 6), width: 180, height: 2, color: _ink)),
          T(s.$1.isEmpty ? 'নাম' : s.$1, s: 20, lh: 28, w: 700, c: _ink, align: TextAlign.center),
          T(s.$2.isEmpty ? 'পদবি' : s.$2, s: 16, lh: 22.4, c: _ink, align: TextAlign.center),
          T('রূপসী বাংলা ক্লাব', s: 16, lh: 22.4, c: _ink, align: TextAlign.center),
        ]),
      );

  @override
  Widget build(BuildContext context) => LetterPad(
        number: number,
        date: date,
        height: null,
        watermark: layout == 'full',
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: layout == 'auto' ? 0 : _room),
          child: Column(
            mainAxisAlignment: layout == 'full' ? MainAxisAlignment.spaceBetween : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RichHtml(html, s: 18, k: 1.7, paper: _ink),
              if (signers.isNotEmpty) Padding(padding: po(t: 30), child: Wrap(alignment: WrapAlignment.spaceAround, spacing: 24, runSpacing: 24, children: [for (final s in signers) _sign(s)])),
            ],
          ),
        ),
      );
}

class NoticeTab extends StatefulWidget {
  const NoticeTab({super.key});

  @override
  State<NoticeTab> createState() => _NoticeTabState();
}

class _NoticeTabState extends State<NoticeTab> {
  final _node = GlobalKey();
  String _template = 'notice', _html = noticeTemplates['notice']!.$3, _number = _newNumber(), _date = todayIso(), _layout = 'auto';
  List<String> _chosen = [...noticeTemplates['notice']!.$2];
  final _people = {for (final e in _signers.entries) e.key: (e.value.$1, e.value.$2)};
  bool _writing = false;

  String get _label => noticeTemplates[_template]!.$1;
  List<(String, String, String)> get _signs => [for (final e in _signers.entries) if (_chosen.contains(e.key)) (_people[e.key]!.$1.trim(), _people[e.key]!.$2.trim(), e.value.$3)];

  Future<void> _use(String key) async {
    if (key == _template) return;
    if (_html != noticeTemplates[_template]!.$3 && !await confirmAction(title: 'নতুন টেমপ্লেট বসাবেন?', text: 'বর্তমান লেখা মুছে যাবে।', confirmText: 'হ্যাঁ, বসান', danger: false)) return;
    if (!mounted) return;
    setState(() {
      final t = noticeTemplates[key]!;
      _template = key;
      _html = t.$3;
      _chosen = [...t.$2];
    });
  }

  Future<void> _record(String _) async {
    try {
      await saveDocument({
        'type': 'notice',
        'number': _number,
        'title': '$_label: ${noticeTitle(_html, _label)}',
        'summary': htmlText(_html, 400),
        'html': _html,
        'data': {'template': _template, 'date': _date, 'layout': _layout, 'signers': [for (final (n, r, _) in _signs) {'name': n, 'role': r}]},
      });
      if (mounted) setState(() => _number = _newNumber());
    } catch (_) {
      await notifyError('নোটিশ তৈরি হয়েছে, কিন্তু সার্ভারে সংরক্ষণ করা যায়নি');
    }
  }

  Widget _signer(String id) {
    final on = _chosen.contains(id), who = _people[id]!;
    return box(
      vs([
        Check(value: on, size: 18, label: id == 'custom' ? 'অন্য কেউ' : _signers[id]!.$1, onChange: (v) => setState(() => v ? _chosen.add(id) : _chosen.remove(id))),
        if (on) ...[
          hs([
            ex(Input(value: who.$1, hint: 'নাম', onChanged: (v) => setState(() => _people[id] = (v, _people[id]!.$2)))),
            ex(Input(value: who.$2, hint: 'পদবি', onChanged: (v) => setState(() => _people[id] = (_people[id]!.$1, v)))),
          ], gap: 8),
        ],
      ], gap: 8),
      bd: on ? C.brand : C.line,
      bg: on ? C.brandA(.05) : null,
      r: 12,
      p: pa(12),
    );
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        DashBody(children: [
          const Head('নোটিশ ও প্যাড', sub: 'ক্লাবের প্যাডে নোটিশ, শোকবার্তা, অভিনন্দন ও নিমন্ত্রণ লিখে ছবি বা PDF করুন'),
          formCard([
            field('টেমপ্লেট', wr([for (final t in noticeTemplates.entries) Tap(onTap: () => _use(t.key), child: box(T(t.value.$1, s: 14, w: 600, c: t.key == _template ? Colors.white : C.ink), bg: t.key == _template ? C.solid : C.ink.withValues(alpha: .05), r: 10, p: pd(13, 8)))], gap: 8)),
            field('স্মারক নম্বর', hs([ex(Input(value: _number, onChanged: (v) => setState(() => _number = v))), IconBtn(onTap: () => setState(() => _number = _newNumber()), icon: 'history', iconSize: 17, size: 44, label: 'নতুন নম্বর')], gap: 6)),
            field('তারিখ', DateInput(value: _date, onChanged: (v) => setState(() => _date = v.isEmpty ? todayIso() : v))),
            field(
              'পাতার মাপ',
              vs([
                for (final l in _layouts.entries)
                  Tap(
                    onTap: () => setState(() => _layout = l.key),
                    child: box(vs([T(l.value.$1, s: 14, w: 600, c: _layout == l.key ? C.brand : null), T(l.value.$2, s: 12, c: C.muted)]), bd: _layout == l.key ? C.brand : C.line, bg: _layout == l.key ? C.brandA(.06) : null, r: 12, p: pd(12, 8)),
                  ),
              ], gap: 8),
            ),
            field('স্বাক্ষর', vs([for (final id in _signers.keys) _signer(id)], gap: 8)),
          ], gap: 18),
          gapH(20),
          hs([ex(T('লেখা বদলাতে প্যাডে চাপ দিন', s: 14, w: 600, c: C.muted)), Btn.soft('লেখা বদলান', icon: 'edit', iconSize: 15, p: pd(14, 9), s: 13, onTap: () => setState(() => _writing = true))], gap: 8),
          gapH(10),
          Tap(
            onTap: () => setState(() => _writing = true),
            label: 'নোটিশের লেখা বদলান',
            child: paperFrame(FittedBox(fit: BoxFit.fitWidth, child: Shot(key: _node, child: IgnorePointer(child: NoticePaper(number: _number, date: _date, html: _html, layout: _layout, signers: _signs))))),
          ),
          gapH(12),
          ExportBar(
            node: _node,
            title: _label,
            fileBase: niceFileName(noticeTitle(_html, _label), detail: 'নং $_number'),
            page: const PageSize(210, 297),
            enabled: !emptyHtml(_html),
            onDone: _record,
          ),
          gapH(10),
          T('প্রতিটি নোটিশের লেখা-কপি “সংরক্ষিত ডকুমেন্ট”-এ জমা হয়।', s: 12, c: C.muted),
        ]),
        if (_writing)
          HtmlEditor(
            title: 'নোটিশের লেখা',
            hint: 'এখানে লিখুন',
            value: _html,
            onDone: (v) => setState(() {
              _writing = false;
              _html = v.isEmpty ? '<p><br></p>' : v;
            }),
          ),
      ]);
}

const _docTypes = {'notice': 'নোটিশ', 'payslip': 'টাকার রশিদ', 'report': 'রিপোর্ট'};
const _docTone = {'notice': 'brand', 'payslip': 'success', 'report': 'accent'};

/// তৈরি করা প্রতিটি নোটিশ, রশিদ ও রিপোর্টের রেকর্ড
class DocumentsTab extends StatefulWidget {
  const DocumentsTab({super.key});

  @override
  State<DocumentsTab> createState() => _DocumentsTabState();
}

class _DocumentsTabState extends State<DocumentsTab> {
  final _paging = Paging(sort: 'created', filters: {'type': ''});
  J _counts = const {};
  String _open = '';

  String _by(J d) {
    final m = mapOf(d['createdBy']);
    return truthy(m['name']) ? str(m['name']) : str(m['email']);
  }

  @override
  Widget build(BuildContext context) => WithMe(builder: (_, me) => _page({for (final t in _docTypes.entries) if (me.can(docRead[t.key]!)) t.key: t.value}));

  /// [kinds]: এই মানুষটির জন্য খোলা ধরনগুলো
  Widget _page(Map<String, String> kinds) => Stack(children: [
        PagedView(
          paging: _paging,
          load: (p) async {
            final data = pageOf(await call('GET', '/api/v1/documents?${p.query}'));
            _counts = mapOf(data['counts']);
            return {...data, if (data['pages'] == null) 'pages': (numOf(data['total']) / p.limit).ceil().clamp(1, 1 << 30)};
          },
          hint: 'নাম, নম্বর বা বিষয় দিয়ে খুঁজুন',
          unit: 'টি ডকুমেন্ট',
          empty: 'কোনো ডকুমেন্ট পাওয়া যায়নি',
          emptyText: 'নতুন কিছু তৈরি করলে এখানে তার রেকর্ড থাকবে।',
          sorts: const [('created', 'তৈরির সময়', 'পুরনো আগে', 'নতুন আগে'), ('title', 'শিরোনাম', 'অ থেকে হ', 'হ থেকে অ'), ('number', 'নম্বর', ascText, descText)],
          filters: kinds.length < 2 ? null : (p, set) => hScroll([
            for (final t in {'': 'সব', ...kinds}.entries)
              Tap(
                onTap: () => set(() => p.filters['type'] = t.key),
                child: () {
                  final on = p.f('type') == t.key, n = t.key.isEmpty ? _counts.values.fold<num>(0, (s, x) => s + numOf(x)) : numOf(_counts[t.key]);
                  return box(hs([T(t.value, s: 13.5, w: 600, c: on ? Colors.white : C.ink), T(bn(n), s: 12, w: 600, c: on ? Colors.white70 : C.muted)], gap: 6, min: true), bg: on ? C.solid : C.ink.withValues(alpha: .05), r: 10, p: pd(12, 9));
                }(),
              ),
          ]),
          exports: (p) => [
            PadButton(
              title: 'সংরক্ষিত ডকুমেন্টের তালিকা',
              note: _docTypes[p.f('type')] ?? '',
              from: p.from,
              to: p.to,
              load: (a, b) async {
                final list = await fetchAll('/api/v1/documents', {'q': p.q, 'type': p.f('type'), 'from': a, 'to': b, 'sort': 'created', 'order': 'asc'});
                return PadData(
                  cols: const [PadCol('#'), PadCol('ধরন'), PadCol('নম্বর'), PadCol('শিরোনাম'), PadCol('তৈরি করেছেন'), PadCol('সময়')],
                  rows: [for (final (i, d) in list.indexed) [bn(i + 1), _docTypes[d['type']] ?? str(d['type']), str(d['number']), str(d['title']), _by(d), dateBn(d['createdAt'], Df.dmyt)]],
                );
              },
            ),
          ],
          head: (_, __) => [Head('সংরক্ষিত ডকুমেন্ট', sub: 'তৈরি করা প্রতিটি ${kinds.length > 1 ? '${kinds.values.take(kinds.length - 1).join(', ')} ও ${kinds.values.last}' : kinds.values.join()}: কে, কবে, কী তৈরি করেছেন')],
          rows: (items, _, __) => rowsCard([
            for (final d in items)
              Tap(
                onTap: () => setState(() => _open = idOf(d)),
                child: Padding(
                  padding: pd(14, 12),
                  child: vs([
                    hs([chip(_docTypes[d['type']] ?? str(d['type']), _docTone[d['type']] ?? 'muted'), ex(T(dateBn(d['createdAt'], Df.dmyt), s: 12, c: C.muted, align: TextAlign.right))], gap: 8),
                    T(str(d['title']), s: 15, w: 600, max: 2),
                    if (truthy(d['summary'])) T(str(d['summary']), s: 13, c: C.muted, max: 1),
                    T(joinParts([if (truthy(d['number'])) 'নং ${d['number']}', _by(d)]), s: 12, c: C.muted),
                  ], gap: 3),
                ),
              ),
          ]),
        ),
        if (_open.isNotEmpty) DocumentSheet(key: ValueKey(_open), id: _open, onClose: () => setState(() => _open = '')),
      ]);
}

/// একটি রেকর্ড; নোটিশ ও রশিদ সংরক্ষিত লেখা থেকে আবার আঁকা হয়
class DocumentSheet extends StatefulWidget {
  const DocumentSheet({super.key, required this.id, required this.onClose});

  final String id;
  final VoidCallback onClose;

  @override
  State<DocumentSheet> createState() => _DocumentSheetState();
}

class _DocumentSheetState extends State<DocumentSheet> {
  final _node = GlobalKey();
  J? _doc;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = mapOf(mapOf(await call('GET', '/api/v1/documents/${widget.id}'))['payload']);
      if (mounted) setState(() => _doc = d);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _retry() {
    setState(() => _error = null);
    _load();
  }

  Widget? _paper(J doc) {
    final d = mapOf(doc['data']);
    if (doc['type'] == 'notice') {
      String sig(String name) => _signers.values.where((s) => s.$1 == name).map((s) => s.$3).firstOrNull ?? '';
      final layout = str(d['layout']);
      return NoticePaper(
        number: str(doc['number']),
        date: str(d['date']),
        html: str(doc['html']),
        layout: layout == 'center' ? 'full' : layout.isEmpty ? 'a4' : layout,
        signers: [for (final s in maps(d['signers'])) (str(s['name']), str(s['role']), sig(str(s['name'])))],
      );
    }
    return doc['type'] == 'payslip' ? SlipPaper(SlipData.saved(str(doc['number']), d)) : null;
  }

  Widget _table(J s) {
    List<String> cells(Object? v) => [for (final x in v is List ? v : const []) '${x ?? ''}'];
    final cols = cells(s['columns']), rows = [for (final r in s['rows'] is List ? s['rows'] as List : const []) cells(r)];
    TableRow row(List<String> r, {bool bold = false, Color? bg}) => TableRow(
          decoration: BoxDecoration(color: bg, border: topLine()),
          children: [for (var i = 0; i < cols.length; i++) Padding(padding: pd(10, 7), child: T(i < r.length ? r[i] : '', s: 13, w: bold ? 700 : 400))],
        );
    return vs([
      if (truthy(s['heading'])) T(str(s['heading']), s: 14, w: 700),
      if (cols.isNotEmpty)
        box(
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Table(
              defaultColumnWidth: const IntrinsicColumnWidth(),
              children: [row(cols, bold: true, bg: C.surface2), for (final r in rows) row(r), if (s['totals'] is List) row(cells(s['totals']), bold: true)],
            ),
          ),
          bd: C.line,
          r: 12,
          clip: true,
        ),
    ], gap: 8);
  }

  @override
  Widget build(BuildContext context) {
    final doc = _doc;
    final title = doc == null || !truthy(doc['title']) ? 'ডকুমেন্ট' : str(doc['title']);
    final paper = doc == null ? null : _paper(doc), d = mapOf(doc?['data']), by = mapOf(doc?['createdBy']);
    Widget info(String l, String v) => vs([T(l, s: 12, c: C.muted), T(v.isEmpty ? '—' : v, s: 14, w: 600)]);
    return Sheet(
      onClose: widget.onClose,
      title: title,
      child: doc == null
          ? (_error != null ? loadFailed(_error!, _retry) : const Loading(rows: 4))
          : vs([
              box(
                grid([
                  info('ধরন', _docTypes[doc['type']] ?? str(doc['type'])),
                  info('নম্বর', str(doc['number'])),
                  info('তৈরির সময়', dateBn(doc['createdAt'], Df.dMLyt)),
                  info('তৈরি করেছেন', truthy(by['name']) ? str(by['name']) : str(by['email'])),
                ], gap: 12),
                bg: C.ink.withValues(alpha: .04),
                r: 16,
                p: pa(14),
              ),
              if (paper != null) ...[
                paperFrame(FittedBox(fit: BoxFit.fitWidth, child: Shot(key: _node, child: IgnorePointer(child: paper)))),
                ExportBar(node: _node, title: title, fileBase: niceFileName(title, detail: truthy(doc['number']) ? 'নং ${doc['number']}' : ''), page: const PageSize(210, 297)),
              ] else
                for (final s in d['sections'] is List ? maps(d['sections']) : d['rows'] is List ? [d] : const <J>[]) _table(s),
              if (truthy(doc['summary']) && doc['type'] != 'notice') T(str(doc['summary']), s: 13.5, c: C.muted),
              hs([Ic('shield', size: 14, c: C.muted), ex(T('স্থায়ী রেকর্ড, এটি মুছে ফেলা যায় না', s: 12, c: C.muted))], gap: 6),
            ], gap: 16),
    );
  }
}

const _oldTools = [
  ('https://subroto23.github.io/rbcpayslip/', 'টাকার রশিদ (পুরনো)', 'আগের পে-স্লিপ তৈরির টুল'),
  ('https://subroto23.github.io/rbcnotice/', 'ক্লাবের প্যাড (পুরনো)', 'সভাপতি ও সাধারণ সম্পাদকের নোটিশ'),
  ('https://subroto23.github.io/Subroto-Notice/', 'প্রচার সম্পাদকের নোটিশ (পুরনো)', 'সুব্রত দাসের নোটিশ প্যাড'),
];

class OldToolsTab extends StatelessWidget {
  const OldToolsTab({super.key});

  @override
  Widget build(BuildContext context) => DashBody(children: [
        const Head('পুরনো টুলস', sub: 'আগের সংস্করণগুলো আলাদা ওয়েবসাইটে খুলবে। নতুন সংস্করণ এই পাতার ট্যাবেই রয়েছে।'),
        vs([
          for (final (url, title, text) in _oldTools)
            Tap(
              onTap: () => openOutside(url),
              child: panel(hs([iconBox('link', size: 48, icon_: 20, r: 16, bg: C.brandA(.1), c: C.brand), ex(vs([T(title, s: 16, w: 700), T(text, s: 13.5, c: C.muted)])), Ic('arrowRight', size: 16, c: C.muted)], gap: 14), p: pa(16)),
            ),
        ], gap: 12),
      ]);
}
