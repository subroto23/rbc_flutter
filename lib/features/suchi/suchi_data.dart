import 'package:rbc_flutter_professional/features/fund/fund_api.dart';
import 'package:rbc_flutter_professional/ui/format.dart';

/*
 * সবার জন্য খোলা কর্মসূচি (লগইন লাগে না)। সার্ভার শুধু খোলা লেখা আর কমিটির নাম পাঠায়; ফোন বা টাকার হিসাব আসে না।
 */

/// একটি কর্মসূচি/দায়িত্বের সময়ের অবস্থা: soon (কত বাকি), live (শেষ হতে কত), done
typedef When = ({String kind, Duration left, DateTime start});

DateTime? momentOf(Object? date, Object? hm) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch('${hm ?? ''}');
  return truthy(date) && m != null ? DateTime.tryParse('${date}T${m[1]!.padLeft(2, '0')}:${m[2]}:00+06:00')?.toUtc() : null;
}

When? whenOf(J r, DateTime now) {
  final s = momentOf(r['date'], r['from']);
  if (s == null) return null;
  var e = momentOf(r['date'], r['to']);
  if (e != null && !e.isAfter(s)) e = e.add(const Duration(days: 1)); // রাত পেরিয়ে শেষ
  if (now.isBefore(s)) return (kind: 'soon', left: s.difference(now), start: s);
  if (now.isBefore(e ?? s.add(const Duration(hours: 1)))) return (kind: 'live', left: e == null ? Duration.zero : e.difference(now), start: s);
  return (kind: 'done', left: Duration.zero, start: s);
}

String two(int n) => bnDigits('$n'.padLeft(2, '0'));

/// "২ দিন ৫ ঘণ্টা" অথবা "০২:১০:০৫"
String shortLeft(Duration d) => d.inDays > 0 ? '${bn(d.inDays)} দিন ${bn(d.inHours % 24)} ঘণ্টা' : '${two(d.inHours % 24)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';

String _day(Object? v) => '${v ?? ''}'.length >= 10 ? '$v'.substring(0, 10) : '';

/// অনুষ্ঠানের তারিখ ও অবস্থা
class Span {
  Span(J event, this.today)
      : start = _day(event['startDate']),
        end = _day(event['endDate']).isEmpty ? _day(event['startDate']) : _day(event['endDate']);

  final String start, end, today;

  static int _gap(String a, String b) => DateTime.parse('${b}T00:00:00Z').difference(DateTime.parse('${a}T00:00:00Z')).inDays;

  bool get running => start.isNotEmpty && today.compareTo(start) >= 0 && today.compareTo(end) <= 0;
  bool get over => end.isNotEmpty && today.compareTo(end) > 0;
  bool get soon => start.isNotEmpty && today.compareTo(start) < 0;
  int get daysLeft => soon ? _gap(today, start) : 0;
  int get dayNo => running ? _gap(start, today) + 1 : 0;
  int get total => start.isEmpty ? 0 : _gap(start, end) + 1;
  DateTime? get opensAt => start.isEmpty ? null : DateTime.parse('${start}T06:00:00+06:00').toUtc();
  String get state => running ? 'live' : soon ? 'soon' : over ? 'done' : '';
}

/// চলমান ও আসন্ন আগে, শেষ হওয়াগুলো পরে
List<(J, Span)> sortedPlans(List<J> events, String today) {
  const rank = {'live': 0, 'soon': 1, '': 2, 'done': 3};
  return [for (final e in events) (e, Span(e, today))]..sort((a, b) {
      final d = rank[a.$2.state]! - rank[b.$2.state]!;
      return d != 0 ? d : a.$2.state == 'done' ? b.$2.start.compareTo(a.$2.start) : a.$2.start.compareTo(b.$2.start);
    });
}

/// পদের মর্যাদাক্রম (ওয়েবের RANK); তালিকার বাইরের পদ সবশেষে, দেওয়া ক্রমেই থাকে
const _rank = [
  'প্রধান উপদেষ্টা', 'উপদেষ্টা', 'সভাপতি', 'আহ্বায়ক', 'সহ-সভাপতি', 'যুগ্ম আহ্বায়ক', 'সাধারণ সম্পাদক', 'সদস্য সচিব', 'সহ-সাধারণ সম্পাদক', 'যুগ্ম সাধারণ সম্পাদক', //
  'কোষাধ্যক্ষ', 'সহ-কোষাধ্যক্ষ', 'সাংগঠনিক সম্পাদক', 'পূজা সম্পাদক', 'প্রচার সম্পাদক', 'সাংস্কৃতিক সম্পাদক', 'ক্রীড়া সম্পাদক', 'দপ্তর সম্পাদক', 'মহিলা বিষয়ক সম্পাদক',
];
const _chief = ['সভাপতি', 'আহ্বায়ক', 'সাধারণ সম্পাদক', 'সদস্য সচিব'];

String postOf(J m) => '${m['post'] ?? ''}'.trim();

/// পদ ছাড়া সাধারণ সদস্য ("সদস্য সচিব" নয়)
final _plain = RegExp(r'^((সাধারণ|কার্যনির্বাহী|কার্যকরী)\s+)?(সদস্য|সদস্যা)?$');

typedef Board = ({List<J> chiefs, List<J> officers, List<J> advisers, List<J> members});

/// সভাপতি ও সাধারণ সম্পাদক (ঠিক দুইজন হলে তবেই আলাদা), বাকি পদ পদের ক্রমে, উপদেষ্টা, সদস্য
Board boardOf(List<J> list) {
  int rank(J m) {
    final i = _rank.indexWhere(postOf(m).startsWith);
    return i < 0 ? 99 : i;
  }

  final sorted = [for (final (i, m) in list.indexed) (i, m)]..sort((a, b) => rank(a.$2) != rank(b.$2) ? rank(a.$2) - rank(b.$2) : a.$1 - b.$1);
  final officers = <J>[], advisers = <J>[], members = <J>[];
  for (final (_, m) in sorted) {
    final post = postOf(m);
    (post.contains('উপদেষ্টা') ? advisers : _plain.hasMatch(post) ? members : officers).add(m);
  }
  final found = [for (final m in officers) if (_chief.contains(postOf(m))) m], chiefs = found.length == 2 ? found : <J>[];
  return (chiefs: chiefs, officers: [for (final m in officers) if (!chiefs.contains(m)) m], advisers: advisers, members: members);
}

class SuchiApi {
  SuchiApi._();

  static Future<List<J>> list() async => maps(await FundApi.call('GET', '/api/v1/funds/public-list'));
  static Future<J> plan(String id) async => mapOf(await FundApi.call('GET', '/api/v1/funds/$id/public'));
}
