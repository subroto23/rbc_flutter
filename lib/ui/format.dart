/// ওয়েবের format.js ও Intl("bn-BD")-এর সাথে মেলানো সংখ্যা ও তারিখ।
typedef J = Map<String, dynamic>;

const _digits = '০১২৩৪৫৬৭৮৯';

/// ইংরেজি অঙ্ক → বাংলা অঙ্ক, বাকি লেখা যেমন আছে।
String bnDigits(Object? v) => '${v ?? ''}'.replaceAllMapped(RegExp('[0-9]'), (m) => _digits[int.parse(m[0]!)]);
String enDigits(Object? v) => '${v ?? ''}'.replaceAllMapped(RegExp('[০-৯]'), (m) => '${_digits.indexOf(m[0]!)}');

/// যেকোনো মান থেকে সংখ্যা (বাংলা অঙ্ক ও কমা চলে); না হলে ০।
double numOf(Object? v) {
  if (v is num) return v.isFinite ? v.toDouble() : 0;
  return double.tryParse(enDigits(v).replaceAll(RegExp(r'[,\s]'), '')) ?? 0;
}

String _group(String whole) {
  if (whole.length <= 3) return whole;
  final head = whole.substring(0, whole.length - 3).replaceAllMapped(RegExp(r'(\d)(?=(\d\d)+$)'), (m) => '${m[1]},');
  return '$head,${whole.substring(whole.length - 3)}';
}

/// 1250.5 → "১,২৫০.৫"
String bn(Object? value, {int digits = 2}) {
  final v = numOf(value);
  var text = v.abs().toStringAsFixed(digits);
  if (text.contains('.')) text = text.replaceFirst(RegExp(r'\.?0+$'), '');
  final parts = text.split('.');
  final out = [_group(parts[0]), ...parts.skip(1)].join('.');
  return bnDigits(v < 0 && out != '0' ? '-$out' : out);
}

/// 1250 → "৳ ১,২৫০"
String taka(Object? value) => '৳\u00A0${bn(value)}';

/// ঋণাত্মক হলে "−৳ ৫০"
String signedTaka(num v) => v < 0 ? '−${taka(-v)}' : taka(v);

/// পূর্ণ টাকায়, চিহ্নসহ (কাগজ ও প্রণামীর পাতায়)
String tk(Object? value) {
  final v = numOf(value).round();
  return '${v < 0 ? '−' : ''}৳ ${bn(v.abs())}';
}

/// সংখ্যা ঘরে বসানোর মতো: 5.0 → "5"
String plain(Object? v) {
  if (v == null || v == '') return '';
  if (v is num) return v == v.roundToDouble() ? '${v.toInt()}' : '$v';
  return '$v';
}

double pct(num a, num b) => b > 0 ? (a / b * 100).clamp(0, 100).toDouble() : 0;

const _short = ['জানু', 'ফেব', 'মার্চ', 'এপ্রি', 'মে', 'জুন', 'জুল', 'আগ', 'সেপ', 'অক্টো', 'নভে', 'ডিসে'];
const _long = ['জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর'];
const _week = ['সোম', 'মঙ্গল', 'বুধ', 'বৃহস্পতি', 'শুক্র', 'শনি', 'রবি'];

/// Intl.DateTimeFormat-এর ঘরগুলোর মতো: dm "৫ জানু", dML "৫ জানুয়ারি" …
enum Df { dm, dML, dmy, dMLy, wdm, wdmy, wsdm, dmt, dmyt, dMLyt, hms, hm, dmy2 }

/// বাংলাদেশ সময় (UTC+6), ফোনের সময় অঞ্চল যা-ই হোক।
DateTime dhaka(DateTime t) => t.toUtc().add(const Duration(hours: 6));

DateTime? parseWhen(Object? v) {
  if (v is DateTime) return v.isUtc ? dhaka(v) : v;
  final text = '${v ?? ''}';
  final t = DateTime.tryParse(text);
  if (t == null) return null;
  return text.length <= 10 ? t : dhaka(t);
}

String dateBn(Object? iso, [Df f = Df.dm]) {
  if (iso == null || iso == '') return '';
  final t = parseWhen(iso);
  if (t == null) return '$iso';
  final d = bnDigits(t.day), y = bnDigits(t.year);
  final s = _short[t.month - 1], l = _long[t.month - 1], w = _week[t.weekday - 1];
  final hour = (t.hour + 11) % 12 + 1, half = t.hour < 12 ? 'AM' : 'PM';
  final hm = '${bnDigits(hour)}:${bnDigits('${t.minute}'.padLeft(2, '0'))}';
  return switch (f) {
    Df.dm => '$d $s',
    Df.dML => '$d $l',
    Df.dmy => '$d $s, $y',
    Df.dMLy => '$d $l, $y',
    Df.wdm => '$wবার $d $l',
    Df.wdmy => '$wবার, $d $l, $y',
    Df.wsdm => '$w $d $l',
    Df.dmt => '$d $s, $hm $half',
    Df.dmyt => '$d $s, $y, $hm $half',
    Df.dMLyt => '$d $l, $y এ $hm $half',
    Df.hms => '$hm:${bnDigits('${t.second}'.padLeft(2, '0'))} $half',
    Df.hm => '$hm $half',
    Df.dmy2 => '$d $s, ${bnDigits('${t.year}'.substring(2))}',
  };
}

String isoDay(DateTime t) => '${t.year}-${'${t.month}'.padLeft(2, '0')}-${'${t.day}'.padLeft(2, '0')}';
String todayIso() => isoDay(dhaka(uiNow()));

/// পরীক্ষায় সময় স্থির রাখার জন্য।
DateTime Function() uiNow = DateTime.now;

String firstLetter(Object? name) => '${name ?? ''}'.trim().isEmpty ? '?' : String.fromCharCode('${name!}'.trim().runes.first).toUpperCase();

/// খালি নয় এমন অংশগুলো জোড়া (JS-এর filter(Boolean).join)।
String joinParts(Iterable<Object?> parts, [String by = ' · ']) =>
    parts.where((p) => p != null && p != '' && p != false && p != 0).join(by);

List<J> maps(Object? v) => v is List ? [for (final x in v) if (x is Map) Map<String, dynamic>.from(x)] : <J>[];
J mapOf(Object? v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
bool truthy(Object? v) => v != null && v != false && v != 0 && v != '';
