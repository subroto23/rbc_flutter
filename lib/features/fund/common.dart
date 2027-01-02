import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/ui/ui.dart';

export 'package:rbc_flutter_professional/features/fund/fund_api.dart';
export 'package:rbc_flutter_professional/features/fund/fund_data.dart' hide fundIcons, fundPalette;
export 'package:rbc_flutter_professional/ui/ui.dart';

/// এন্ট্রির ধরন: নাম, চিহ্ন (+ টাকা আসে, − টাকা যায়), রং ও আইকন
class Kind {
  const Kind(this.label, this.sign, this.hue, this.icon, {this.light = 700, this.night = 400});

  final String label, sign, hue, icon;
  final int light, night;

  Color get tone => hue == 'slate' ? dl(tw('slate', 600), tw('slate', 300)) : dl(tw(hue, light), tw(hue, night));
  Color get bg => hue == 'slate' ? dl(tw('slate', 100), tw('slate', 500, .1)) : tint(hue);
  Color get dot => tw(hue, hue == 'slate' ? 400 : 500);
}

const kinds = <String, Kind>{
  'income': Kind('আয়', '+', 'emerald', 'up'),
  'expense': Kind('ব্যয়', '−', 'rose', 'down'),
  'advance': Kind('অগ্রিম', '−', 'amber', 'wallet'),
  'refund': Kind('অগ্রিম ফেরত', '+', 'sky', 'undo'),
  'out': Kind('অন্যত্র পাঠানো', '−', 'slate', 'arrowRight'),
  'handover': Kind('হস্তান্তর', '⇄', 'violet', 'users', night: 300),
  'credit': Kind('বাকিতে কেনা', '−', 'orange', 'doc', night: 300),
  'return': Kind('জিনিস ফেরত', '+', 'cyan', 'undo', night: 300),
  'settle': Kind('দোকানের বাকি শোধ', '−', 'teal', 'check', night: 300),
};

/// চুক্তির কাজ (ডেকোরেটর, ঢাকি, পুরোহিত …): পরিমাণ নয়, শুধু টাকা
const lumpUnit = 'চুক্তি';
const entryStatus = {'pending': 'অপেক্ষমাণ', 'approved': 'অনুমোদিত', 'rejected': 'বাতিল'};
const eventStatus = {'planning': 'পরিকল্পনা', 'active': 'চলমান', 'closed': 'হিসাব বন্ধ'};
const roleBn = {'admin': 'অ্যাডমিন', 'moderator': 'মডারেটর', 'rbc': 'ক্লাব সদস্য', 'villagers': 'গ্রামবাসী', 'user': 'সাধারণ সদস্য'};
const nobody = 'নির্দিষ্ট নয়';
const whatsAppGroupUrl = 'https://chat.whatsapp.com/IyUAlyoGShl7AJMyxDY6Ev';

/// কর্মসূচি/কমিটির খোলা পাতা শুধু "সবাই" হলে
bool isOpenPage(J event) => !truthy(event['visibility']) || event['visibility'] == 'public';

String n2(num v) => bnDigits(plain((v * 100).round() / 100));

/// একক সহ পরিমাণ, যেমন ১.৫ কেজি বা ২০০ গ্রাম
String qtyText(Object? num, Object? unit) => truthy(num) ? '${n2(numOf(num))} ${unit ?? ''}'.trim() : '';

/// খাতে মোট কেনা: {mass: গ্রাম, vol: মিলি, অন্য একক: সংখ্যা} → "১ কেজি ৫০০ গ্রাম, ৩ প্যাকেট"
String boughtText(Object? b) {
  final out = <String>[];
  mapOf(b).forEach((fam, raw) {
    final v = numOf(raw);
    if (v == 0) return;
    if (fam == 'mass' || fam == 'vol') {
      final big = (v / 1000).floor(), small = (v - big * 1000).round();
      final u = fam == 'mass' ? const ['কেজি', 'গ্রাম'] : const ['লিটার', 'মিলি'];
      out.add(joinParts([if (big != 0) '${n2(big)} ${u[0]}', if (small != 0) '${n2(small)} ${u[1]}'], ' '));
    } else {
      out.add('${n2(v)} $fam');
    }
  });
  return out.join(', ');
}

String str(Object? v) => '${v ?? ''}';
String idOf(J x) => str(x['_id']);

/// একটি তহবিলের পাতা থেকে ভেতরের অংশগুলোতে যা যায়।
class FundScope {
  FundScope({required this.id, required this.data, required this.reload, required this.go, required this.openEntry, required this.ask, required this.myName, this.loaded = true});

  final String id;
  final J data;
  final Future<void> Function() reload;
  final void Function(String tab) go;

  /// নতুন লেনদেন (preset) বা বদল (entry)
  final void Function({J? preset, J? entry}) openEntry;

  /// প্রশ্নের ফর্ম খোলা; প্রসঙ্গ না দিলে ফর্মেই বাছা যায়
  final void Function(J? about) ask;
  final String myName;
  final bool loaded;

  J get event => mapOf(data['event']);
  J get me => mapOf(data['me']);
  J get totals => mapOf(data['totals']);
  bool get manager => truthy(me['manager']);
  bool get member => truthy(me['member']);
  bool get superAdmin => truthy(me['super']) || truthy(me['admin']);
  bool get locked => truthy(me['locked']);
}
