import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart';

/*
 * টাকার রশিদ (ওয়েবের PayslipTool): ফর্ম, রশিদের ছবি, আর মাসিক চাঁদা জমার পর নিজে থেকে পূরণ করা রশিদ।
 */

const _payers = {
  'চন্দন দাস': 'সভাপতি', 'মনোজ দাস': 'সাধারণ-সম্পাদক', 'মিলন দাস': 'সহ-সভাপতি', 'রনোজ দাস': 'উপদেষ্টা', 'সমীর দাস': 'কার্যনির্বাহী সদস্য', 'সুজয় দাস': 'কার্যনির্বাহী সদস্য', //
  'রঞ্জন দাস': 'কার্যনির্বাহী সদস্য', 'বিলাস দাস': 'কার্যনির্বাহী সদস্য', 'গৌরঙ্গ রায়': 'কার্যনির্বাহী সদস্য', 'তন্ময় দাস': 'ধর্মীয়-সম্পাদক', 'সিদ্ধার্থ দাস': 'কার্যনির্বাহী সদস্য', //
  'উজ্জ্বল দাস': 'কার্যনির্বাহী সদস্য', 'সৌরভ দাস': 'অর্থ-সম্পাদক', 'সুব্রত দাস': 'প্রচার-সম্পাদক', 'দীপ্ত দাস': 'কার্যনির্বাহী সদস্য', 'সিমান্ত সরকার': 'সদস্য', 'সজীব দাস': 'সদস্য', //
  'প্রান্ত দাস': 'সদস্য', 'অনিক দাস': 'সদস্য', 'বাঁধন দাস': 'সদস্য', 'শ্রাবণ দাস': 'সদস্য',
};

/// নাম → (পদবি, স্বাক্ষরের ছবি, মাধ্যম)
const _receivers = {
  'সৌরভ দাস': ('অর্থ-সম্পাদক', 'pay-sig-sourov', 'cash'),
  'সুব্রত দাস': ('প্রচার-সম্পাদক', 'pay-sig-subroto', 'mobile'),
  'গৌরঙ্গ রায়': ('কার্যনির্বাহী সদস্য', '', 'cash'),
  'সিমান্ত সরকার': ('সদস্য', 'pay-sig-semanto', 'cash'),
};
const _sources = {
  'monthly': 'মাসিক চাঁদা', 'saraswati': 'সরস্বতী পুজার প্রণামী', 'durga': 'দূর্গা পুজার প্রণামী', 'kali': 'কালী পুজার প্রণামী', 'saraswatiExtra': 'সরস্বতী পূজা অতিরিক্ত অর্থ', //
  'durgaExtra': 'দূর্গাপূজা অতিরিক্ত অর্থ', 'kaliExtra': 'কালী পুজার অতিরিক্ত অর্থ', 'bastuExtra': 'বাস্তপুজা অতিরিক্ত অর্থ', 'chaitraExtra': 'চৈত্র পূজা অতিরিক্ত অর্থ', 'land': 'জমি লিজ বাবদ', 'admission': 'সদস্য ভর্তি ফর্ম',
};
const _methods = {'cash': 'নগদ গ্রহণ', 'mobile': 'মোবাইল ব্যাংকিং', 'bank': 'ব্যাংকের মাধ্যমে'};
const _months = ['জানুয়ারী', 'ফেব্রুয়ারী', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর'];
const _defaultNote = 'দয়া করে প্রতি মাসের ৫ তারিখের মধ্যে মাসিক চাঁদা প্রদান করুন।';

/// রশিদের এক সারি
class SlipRow {
  const SlipRow({required this.label, required this.period, required this.paid, required this.due, required this.status, this.note = ''});

  final String label, period, status, note;
  final double paid, due;

  J toJson() => {'label': label, 'period': period, 'paid': paid, 'due': due, 'status': status, 'note': note};
}

/// মাসিক চাঁদা: যে মাস পর্যন্ত দেওয়া হলো তার পর থেকে এ মাস পর্যন্ত প্রতি মাস ৫০ টাকা বাকি (অগ্রিম হলে ঋণাত্মক)
SlipRow monthlySlip({required int fromMonth, required int fromYear, required int toMonth, required int toYear, required double amount, String label = 'মাসিক চাঁদা', String note = '', DateTime? now}) {
  final t = now ?? DateTime.parse(todayIso());
  final months = 12 * (t.year - toYear) - toMonth + t.month;
  return SlipRow(
    label: label,
    period: '${_months[fromMonth - 1]} $fromYear থেকে ${_months[toMonth - 1]} $toYear পর্যন্ত',
    paid: amount,
    due: months * 50,
    status: months < 0 ? 'মাসিক চাঁদা ${-months} মাস অগ্রীম প্রদান' : months == 0 ? 'মাসিক চাঁদা সম্পূর্ণ পরিশোধ' : 'মাসিক চাঁদা $months মাস বকেয়া',
    note: note,
  );
}

SlipRow otherSlip({required String label, required String year, required double total, required double amount, String note = ''}) {
  final due = total - amount;
  return SlipRow(
    label: label,
    period: year,
    paid: amount,
    due: due,
    status: due > 0 ? 'দ্রুত মন্দির উন্নায়নের বকেয়া প্রদান করুন' : due == 0 ? 'পরিশোধ' : 'মন্দির উন্নায়নের অনুদান হিসাবে ${plain(-due)} টাকা জমা হয়েছে',
    note: note,
  );
}

class SlipData {
  const SlipData({required this.invoice, required this.date, this.payer = '', this.payerRole = '', this.receiver = '', this.receiverRole = '', this.sig = '', this.rows = const [], this.methods = const {}, this.extra = const [], this.payNote = '', this.note = ''});

  /// সংরক্ষিত রেকর্ড থেকে
  factory SlipData.saved(String number, J d) {
    final payer = mapOf(d['payer']), got = mapOf(d['receiver']), by = [for (final m in d['methods'] is List ? d['methods'] as List : const []) '$m'];
    return SlipData(
      invoice: int.tryParse(enDigits(number)) ?? 0,
      date: str(d['date']),
      payer: str(payer['name']),
      payerRole: str(payer['role']),
      receiver: str(got['name']),
      receiverRole: str(got['role']),
      sig: _receivers[got['name']]?.$2 ?? '',
      rows: [for (final r in maps(d['rows'])) SlipRow(label: str(r['label']), period: str(r['period']), paid: numOf(r['paid']), due: numOf(r['due']), status: str(r['status']), note: str(r['note']))],
      methods: {for (final e in _methods.entries) if (by.contains(e.value)) e.key},
      extra: [for (final m in by) if (m.isNotEmpty && !_methods.containsValue(m)) m],
      payNote: str(d['payNote']),
      note: d['note'] == _defaultNote ? '' : str(d['note']),
    );
  }

  final int invoice;
  final String date, payer, payerRole, receiver, receiverRole, sig, payNote, note;
  final List<SlipRow> rows;
  final Set<String> methods;
  final List<String> extra;

  double get paid => rows.fold(0, (s, r) => s + r.paid);
  double get due => rows.fold(0, (s, r) => s + math.max(r.due, 0));
}

/// রশিদের কাগজ, ৮০০px চওড়া; আসল রশিদের নকশাই রাখা
class SlipPaper extends StatelessWidget {
  const SlipPaper(this.d, {super.key});

  final SlipData d;

  static const _blue = Color(0xFF0000FF), _ink = Color(0xFF3D3D3D);

  static Widget _t(String t, {double s = 16, int w = 400, Color c = _ink, TextAlign? align, TextDecoration? deco, double k = 1.3}) => T(t, s: s, lh: s * k, w: w, c: c, align: align, deco: deco);

  String get _date {
    final t = DateTime.tryParse(d.date) ?? DateTime.parse(todayIso());
    const week = ['সোমবার', 'মঙ্গলবার', 'বুধবার', 'বৃহস্পতিবার', 'শুক্রবার', 'শনিবার', 'রবিবার'];
    return '${t.day} , ${_months[t.month - 1]} ${t.year} , ${week[t.weekday - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final unpaid = d.rows.any((r) => r.due > 0);
    final rows = d.rows.isEmpty ? const [SlipRow(label: '', period: '', paid: 0, due: 0, status: '')] : d.rows;
    Widget cell(Widget child, int flex) => Expanded(flex: flex, child: Padding(padding: pa(10), child: child));
    Widget head(String t, int flex) => cell(_t(t, s: 18, w: 700, c: Colors.white, align: TextAlign.center), flex);
    Widget tick(String l) => hs([const Ic('check', size: 15, c: Color(0xFF0075FF), stroke: 3), _t(l)], gap: 3, min: true);
    Widget total(String l, double v, Color c) => Container(
          padding: const EdgeInsets.fromLTRB(10, 10, 30, 10),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFF676767), width: .6))),
          child: hs([_t(l, w: 700, c: Colors.black), _t(plain(v), s: 30, w: 700, c: c)], gap: 4, min: true),
        );
    final names = {for (final e in _methods.entries) if (d.methods.contains(e.key)) e.value, ...d.extra};
    return MediaQuery.withNoTextScaling(
      child: Container(
        width: 800,
        color: Colors.white,
        padding: pa(30),
        child: Container(
          decoration: BoxDecoration(border: Border.all(color: _blue, width: 3)),
          child: vs([
            Padding(padding: pa(5), child: _t('" ঈশ্বর সর্বশক্তিমান "', s: 14, align: TextAlign.center)),
            Padding(
              padding: const EdgeInsets.fromLTRB(30, 0, 30, 20),
              child: hs([
                hs([
                  Image.asset('assets/images/club_logo.jpg', width: 50, height: 50),
                  vs([_t('রূপসী বাংলা ক্লাব', s: 25, w: 700, c: _blue), _t('কাদিরদী,বোয়ালমারী,ফরিদপুর', s: 12)], x: left),
                ], gap: 5, min: true),
                vs([
                  _t('টাকার রশিদ', s: 20, w: 700, c: _blue),
                  TR([b('#নং '), sp('${d.invoice}')], s: 16, lh: 24, c: _ink),
                  _t(_date),
                ], x: CrossAxisAlignment.end, gap: 2),
              ], m: MainAxisAlignment.spaceBetween),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(30, 0, 30, 20),
              child: hs([
                vs([
                  _t('প্রদানকারীর নামঃ', w: 700),
                  _t(d.payer, s: 20, w: 700, c: _blue),
                  if (d.payer.isEmpty) _t('.........') else ...[_t(d.payerRole.isEmpty ? 'সদস্য' : d.payerRole), _t('রূপসী বাংলা ক্লাব'), _t('কাদিরদী,বোয়ালমারী,ফরিদপুর')],
                ], x: left),
                fx(Padding(padding: po(l: 30), child: _t(d.rows.isEmpty ? '' : d.rows.last.status, c: const Color(0xFFFF0000), align: TextAlign.right))),
              ], m: MainAxisAlignment.spaceBetween, x: top),
            ),
            Container(color: _blue, child: hs([head('অর্থের বিবরণ', 3), head('বছর', 3), head('জমা টাকা', 2), head('বকেয়া টাকা', 2)])),
            for (final r in rows)
              Container(
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: _ink))),
                child: hs([
                  cell(vs([_t(r.label, w: 700), if (r.note.isNotEmpty) Padding(padding: po(t: 3), child: _t(r.note, s: 12, c: const Color(0xFF555555)))]), 3),
                  cell(_t(r.period, align: TextAlign.center), 3),
                  cell(_t(d.rows.isEmpty ? '' : plain(r.paid), align: TextAlign.center), 2),
                  cell(_t(d.rows.isEmpty ? '' : plain(r.due), align: TextAlign.center), 2),
                ]),
              ),
            hs([
              ex(Padding(
                padding: pd(10, 20),
                child: vs([
                  _t('পরিশোধের মাধ্যম', w: 700),
                  wr([for (final n in names) tick(n)], gap: 12, run: 4),
                  if (d.payNote.trim().isNotEmpty) _t(d.payNote.trim(), s: 13),
                ], gap: 8, x: left),
              )),
              Padding(padding: po(t: 10, b: 20), child: IntrinsicWidth(child: vs([total('মোট প্রদানঃ', d.paid, const Color(0xFF008000)), total('মোট বকেয়াঃ', d.due, const Color(0xFFFF0000))]))),
            ], x: top),
            Padding(
              padding: pd(80, 10),
              child: hs([
                Image.asset('assets/images/tools/${unpaid ? 'unpaid' : 'paid'}.png', width: 150, height: 150),
                vs([
                  SizedBox(height: 74, width: 200, child: d.sig.isEmpty ? null : Image.asset('assets/images/tools/${d.sig}.png', fit: BoxFit.contain, alignment: Alignment.bottomLeft)),
                  _t('গ্রহণকারীর স্বাক্ষর', w: 700, deco: TextDecoration.underline),
                  gapH(5),
                  _t(d.receiver, w: 700),
                  _t(d.receiverRole),
                ], x: left),
              ], m: MainAxisAlignment.spaceBetween),
            ),
            Container(margin: po(t: 32), height: 1, color: const Color(0xFF999999)),
            Padding(
              padding: pa(30),
              child: vs([
                _t('নোটিশঃ', s: 22, w: 700, c: const Color(0xFFFF0000), align: TextAlign.center, deco: TextDecoration.underline),
                gapH(10),
                if (d.note.trim().isNotEmpty) _t(d.note.trim(), s: 18, align: TextAlign.center) else ...[_t('**** ধন্যবাদ! ****', s: 18, align: TextAlign.center), _t(_defaultNote, s: 14, c: const Color(0xFF008000), align: TextAlign.center)],
                Container(margin: po(t: 30), color: const Color(0xFF00FFFF), padding: pa(5), child: _t('bkash Number: 01765777445 | | Email: rupashi.bangla.club@gmail.com | | KrishiBank No: 0817-0311123239 (kadirdi Branch)', s: 11, align: TextAlign.center)),
                Container(margin: po(t: 5), color: const Color(0xFFFF7F50), padding: pa(5), child: _t('Another Email: support@rbcweb.site | | info@rbcweb.site | | subroto@rbcweb.site', s: 11, c: Colors.white, align: TextAlign.center)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// চাঁদা জমার পর: কোন মাসগুলো পরিশোধ হলো, আর পূরণ করা রশিদ
class PayslipScreen extends StatelessWidget {
  const PayslipScreen({super.key, required this.monthly, required this.receiver});

  /// সার্ভারের উত্তর: {name, period:{from,to}, paidMonths, amount}
  final J monthly;
  final String receiver;

  @override
  Widget build(BuildContext context) {
    final period = mapOf(monthly['period']), from = mapOf(period['from']), to = mapOf(period['to']);
    int n(Object? v) => numOf(v).toInt();
    String label(J m) => '${_months[(n(m['month']) - 1).clamp(0, 11)]} ${bnDigits(n(m['year']))}';
    Widget item(String l, String v, {Color? c}) => vs([T(l, s: 12, c: C.muted), T(v, s: 16, lh: 24, w: 600, c: c)]);
    return WebFrame(
      child: Builder(
        builder: (context) => Column(children: [
          TopBar(title: 'চাঁদা জমা হয়েছে — রশিদ তৈরি করুন', subtitle: 'মিলিয়ে নিন, প্রয়োজনে বদলান, তারপর নামান', onBack: () => Navigator.maybePop(context)),
          ex(PayslipEditor(
            embedded: true,
            payer: str(monthly['name']),
            receiver: receiver,
            rows: [monthlySlip(fromMonth: n(from['month']), fromYear: n(from['year']), toMonth: n(to['month']), toYear: n(to['year']), amount: numOf(monthly['amount']))],
            before: box(
              vs([
                item('সদস্য', str(monthly['name'])),
                item('যে মাসগুলোর চাঁদা পরিশোধ হলো', '${label(from)} থেকে ${label(to)} পর্যন্ত (${bn(monthly['paidMonths'])} মাস)'),
                item('মোট জমা', taka(monthly['amount']), c: C.success),
              ], gap: 10),
              bg: C.success.withValues(alpha: .06),
              bd: C.success.withValues(alpha: .3),
              r: 16,
              p: pa(16),
              mg: po(b: 20),
            ),
          )),
        ]),
      ),
    );
  }
}

class PayslipEditor extends StatefulWidget {
  const PayslipEditor({super.key, this.payer = '', this.receiver = '', this.rows = const [], this.embedded = false, this.before});

  final String payer, receiver;
  final List<SlipRow> rows;
  final bool embedded;
  final Widget? before;

  @override
  State<PayslipEditor> createState() => _PayslipEditorState();
}

class _PayslipEditorState extends State<PayslipEditor> {
  final _node = GlobalKey();
  late String _payer = widget.payer, _payerRole = _payers[widget.payer] ?? '';
  late String _receiver = widget.receiver, _receiverRole = _receivers[widget.receiver]?.$1 ?? '', _sig = _receivers[widget.receiver]?.$2 ?? '';
  late Set<String> _by = {_receivers[widget.receiver]?.$3 ?? 'cash'};
  late final List<SlipRow> _rows = [...widget.rows];
  String _extra = '', _payNote = '', _note = '';
  int _invoice = _newInvoice();

  // নতুন সারি
  String _label = '', _source = '', _total = '', _amount = '', _rowNote = '';
  final _today = DateTime.parse(todayIso());
  late String _fromM = '1', _fromY = '${_today.year}', _toM = '${_today.month}', _toY = '${_today.year}', _year = '${_today.year}';

  static int _newInvoice() => math.Random().nextInt(10000000) + 1;

  SlipData get _data => SlipData(
        invoice: _invoice,
        date: todayIso(),
        payer: _payer.trim(),
        payerRole: _payerRole.trim(),
        receiver: _receiver.trim(),
        receiverRole: _receiverRole.trim(),
        sig: _sig,
        rows: _rows,
        methods: _by,
        extra: [for (final m in _extra.split(',')) if (m.trim().isNotEmpty) m.trim()],
        payNote: _payNote,
        note: _note,
      );

  Future<void> _add() async {
    final amount = numOf(_amount);
    if (_label.trim().isEmpty) return notifyError('অর্থের ধরন নির্বাচন করুন বা লিখুন');
    if (amount <= 0) return notifyError('প্রদানকৃত অর্থের পরিমাণ লিখুন');
    final monthly = _source == 'monthly';
    if (!monthly && _total.trim().isEmpty) return notifyError('বর্তমান মোট পাওনা অর্থের পরিমাণ লিখুন');
    setState(() {
      _rows.add(monthly
          ? monthlySlip(fromMonth: int.parse(_fromM), fromYear: int.parse(_fromY), toMonth: int.parse(_toM), toYear: int.parse(_toY), amount: amount, label: _label.trim(), note: _rowNote.trim())
          : otherSlip(label: _label.trim(), year: _year, total: numOf(_total), amount: amount, note: _rowNote.trim()));
      _total = _amount = _rowNote = '';
    });
  }

  String get _problem {
    final d = _data;
    if (d.payer.isEmpty) return 'অর্থ প্রদানকারীর নাম নির্বাচন করুন বা লিখুন';
    if (d.receiver.isEmpty) return 'অর্থ গ্রহণকারীর নাম নির্বাচন করুন বা লিখুন';
    if (d.methods.isEmpty && d.extra.isEmpty) return 'পরিশোধের মাধ্যম নির্বাচন করুন';
    return d.rows.isEmpty ? 'অন্তত একটি অর্থের উৎস যোগ করুন' : '';
  }

  void _record(String _) {
    final d = _data;
    saveDocument({
      'type': 'payslip',
      'number': '${d.invoice}',
      'title': 'টাকার রশিদ — ${d.payer}',
      'summary': 'মোট প্রদান ${plain(d.paid)} টাকা, মোট বকেয়া ${plain(d.due)} টাকা · গ্রহণকারী ${d.receiver}',
      'data': {
        'date': d.date,
        'payer': {'name': d.payer, 'role': d.payerRole.isEmpty ? 'সদস্য' : d.payerRole},
        'receiver': {'name': d.receiver, 'role': d.receiverRole},
        'methods': [for (final m in d.methods) _methods[m], ...d.extra],
        'payNote': d.payNote.trim(),
        'rows': [for (final r in d.rows) r.toJson()],
        'totalPaid': d.paid,
        'totalDue': d.due,
        'note': d.note.trim().isEmpty ? _defaultNote : d.note.trim(),
      },
    }).then((_) {
      if (mounted) setState(() => _invoice = _newInvoice());
    }).catchError((Object _) {
      notifyError('রশিদ তৈরি হয়েছে, কিন্তু সার্ভারে সংরক্ষণ করা যায়নি');
    });
  }

  Widget _people() => formCard([
        const T('প্রদানকারী ও গ্রহণকারী', s: 17, lh: 26, w: 700),
        field(
          'প্রদানকারীর নাম',
          vs([
            Combo(
              live: true,
              value: _payer,
              hint: 'নাম খুঁজুন বা লিখুন',
              options: [for (final e in _payers.entries) Opt(e.key, hint: e.value)],
              onChange: (v, o) => setState(() {
                _payer = v;
                if (o != null) _payerRole = o.hint;
              }),
            ),
            Input(value: _payerRole, hint: 'পদবি (যেমন: সদস্য)', onChanged: (v) => setState(() => _payerRole = v)),
          ], gap: 8),
        ),
        field(
          'গ্রহণকারীর নাম',
          vs([
            Combo(
              live: true,
              value: _receiver,
              hint: 'নাম খুঁজুন বা লিখুন',
              options: [for (final e in _receivers.entries) Opt(e.key, hint: e.value.$1)],
              onChange: (v, o) => setState(() {
                final known = _receivers[v];
                _receiver = v;
                if (known != null) {
                  _receiverRole = known.$1;
                  _by = {known.$3};
                } else if (_sig.isNotEmpty) {
                  _receiverRole = '';
                }
                _sig = known?.$2 ?? '';
              }),
            ),
            Input(value: _receiverRole, hint: 'পদবি (যেমন: অর্থ-সম্পাদক)', onChanged: (v) => setState(() => _receiverRole = v)),
            if (_receiver.trim().isNotEmpty && _sig.isEmpty) T('এই নামের সংরক্ষিত স্বাক্ষর নেই — রশিদে স্বাক্ষরের ঘর ফাঁকা থাকবে।', s: 12, c: C.muted),
          ], gap: 8),
        ),
        field(
          'পরিশোধের মাধ্যম',
          vs([
            wr([
              for (final e in _methods.entries)
                box(
                  Check(value: _by.contains(e.key), label: e.value, onChange: (v) => setState(() => v ? _by.add(e.key) : _by.remove(e.key))),
                  bd: _by.contains(e.key) ? C.brand : C.line,
                  bg: _by.contains(e.key) ? C.brandA(.06) : null,
                  r: 12,
                  p: pd(12, 8),
                ),
            ], gap: 8),
            Input(value: _extra, hint: 'অন্য মাধ্যম (যেমন: বিকাশ, নগদ, চেক)', onChanged: (v) => setState(() => _extra = v)),
            Input(value: _payNote, hint: 'নোট (যেমন: TrxID / চেক নং)', onChanged: (v) => setState(() => _payNote = v)),
            T('একাধিক মাধ্যম কমা দিয়ে লিখুন। নোট রশিদের ছবিতে মাধ্যমের নিচে দেখাবে।', s: 12, c: C.muted),
          ], gap: 8),
        ),
      ]);

  Widget _moneyPart() {
    final monthly = _source == 'monthly';
    final months = [for (var i = 0; i < 12; i++) Opt(monthsBn[i], value: '${i + 1}')];
    final years = [for (var y = 2020; y <= _today.year + 3; y++) Opt(bnDigits(y), value: '$y')];
    Widget pick(String l, String v, List<Opt> o, ValueChanged<String> set) => field(l, Pick(value: v, options: o, onChange: (x) => setState(() => set(x))));
    Widget money(String l, String v, ValueChanged<String> set) => field(l, Input(value: v, number: true, allow: moneyChars, hint: 'টাকা', onChanged: set));
    return formCard([
      const T('অর্থের উৎস', s: 17, lh: 26, w: 700),
      field(
        'অর্থের ধরন',
        Combo(
          live: true,
          value: _label,
          hint: 'ধরন খুঁজুন বা নতুন লিখুন',
          options: [for (final e in _sources.entries) Opt(e.value, value: e.key)],
          onChange: (v, o) => setState(() {
            _label = v;
            _source = o?.value ?? _sources.entries.where((e) => e.value == v.trim()).firstOrNull?.key ?? (v.trim().isEmpty ? '' : 'custom');
          }),
        ),
      ),
      if (_source.isNotEmpty)
        box(
          vs([
            if (monthly) ...[
              hs([ex(pick('শুরুর মাস', _fromM, months, (v) => _fromM = v)), ex(pick('শুরুর সাল', _fromY, years, (v) => _fromY = v))], gap: 10),
              hs([ex(pick('শেষ মাস', _toM, months, (v) => _toM = v)), ex(pick('শেষ মাসের সাল', _toY, years, (v) => _toY = v))], gap: 10),
            ] else
              hs([ex(pick('বছর', _year, years, (v) => _year = v)), ex(money('বর্তমান মোট পাওনা', _total, (v) => _total = v))], gap: 10),
            money('প্রদানকৃত অর্থ', _amount, (v) => _amount = v),
            field('নোট (ঐচ্ছিক — রশিদে এই সারির নিচে দেখাবে)', Input(value: _rowNote, hint: 'যেমন: আংশিক পরিশোধ, বাকি পরের মাসে', onChanged: (v) => _rowNote = v)),
            Btn('রশিদে যোগ করুন', icon: 'plus', iconSize: 16, full: true, onTap: _add),
          ], gap: 12),
          bg: C.ink.withValues(alpha: .04),
          r: 12,
          p: pa(16),
        ),
      if (_rows.isEmpty)
        const Empty('এখনো কোনো উৎস যোগ করা হয়নি। একাধিক উৎস থাকলে একে একে যোগ করুন।')
      else
        box(
          divided([
            for (final (i, r) in _rows.indexed)
              Padding(
                padding: pd(12, 8),
                child: hs([
                  ex(vs([T(r.label, s: 14, w: 600), T(joinParts([r.period, 'জমা ${bn(r.paid)}', 'বকেয়া ${bn(r.due)}', r.note]), s: 12, c: C.muted)])),
                  IconBtn(onTap: () => setState(() => _rows.removeAt(i)), icon: 'trash', iconSize: 16, c: C.danger, label: 'মুছুন'),
                ], gap: 12),
              ),
          ]),
          bd: C.line,
          r: 12,
        ),
    ], gap: 16);
  }

  @override
  Widget build(BuildContext context) {
    final d = _data, problem = _problem;
    final preview = vs([
      T('প্রিভিউ', s: 14, w: 600, c: C.muted),
      SingleChildScrollView(child: paperFrame(FittedBox(fit: BoxFit.fitWidth, child: Shot(key: _node, child: SlipPaper(d))))),
      if (problem.isNotEmpty) note(problem, bg: tint('amber'), c: tone('amber')),
      ExportBar(node: _node, title: 'টাকার রশিদ', fileBase: niceFileName('টাকার রশিদ', detail: joinParts([d.payer, 'নং ${d.invoice}'], ' - ')), page: const PageSize(210, 297), enabled: problem.isEmpty, onDone: _record),
      T('প্রতিটি রশিদের লেখা-কপি “সংরক্ষিত ডকুমেন্ট”-এ জমা হয়।', s: 12, c: C.muted),
    ], gap: 10);
    final form = [
      _people(),
      _moneyPart(),
      formCard([field('মন্তব্য (রশিদের নোটিশে দেখাবে)', Input(value: _note, lines: 3, hint: _defaultNote, onChanged: (v) => setState(() => _note = v)))]),
    ];
    return DashBody(children: [
      if (widget.before != null) widget.before!,
      if (!widget.embedded) const Head('টাকার রশিদ', sub: 'সদস্যের প্রদানকৃত অর্থের রশিদ তৈরি করুন'),
      // জমার পর রশিদ আগে, বদলানোর ফর্ম নিচে
      vs(widget.embedded ? [preview, ...form] : [...form, preview], gap: 20),
    ]);
  }
}
