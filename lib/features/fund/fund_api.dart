import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/ui/format.dart';

/// তহবিলের সার্ভার অনুরোধ (ওয়েবের fundApi-এর সমান)।
class FundApi {
  FundApi._();

  static const _root = '/api/v1/funds';

  static Future<dynamic> call(String method, String path, [Object? body]) async {
    final r = await ApiClient.instance.dio.request<dynamic>(path, data: body, options: Options(method: method, sendTimeout: const Duration(seconds: 25)));
    final data = r.data;
    return data is Map ? data['payload'] : null;
  }

  static String _q(String v) => Uri.encodeQueryComponent(v);

  static Future<List<J>> list() async => maps(await call('GET', _root));
  static Future<List<J>> campaigns() async => maps(await call('GET', '$_root/campaigns'));
  static Future<List<J>> campaignNames(String id) async => maps(await call('GET', '$_root/campaigns/$id/names'));
  static Future<J> backup() async => mapOf(await call('POST', '/api/v1/backup/sheets'));
  static Future<J> backupStatus() async => mapOf(await call('GET', '/api/v1/backup/status'));
  static Future<List<J>> people(String q) async => maps(await call('GET', '$_root/people?q=${_q(q)}'));
  static Future<J> catalog() async => mapOf(await call('GET', '$_root/catalog'));
  static Future<J> catalogAdd(J body) async => mapOf(await call('POST', '$_root/catalog', body));
  static Future<void> catalogEdit(Object cid, J body) => call('PATCH', '$_root/catalog/$cid', body);
  static Future<void> catalogRemove(Object cid) => call('DELETE', '$_root/catalog/$cid');
  static Future<void> catalogGroup(J body) => call('PATCH', '$_root/catalog-group', body);

  static Future<J> overview(String id) async => mapOf(await call('GET', '$_root/$id'));
  static Future<J> entries(String id, [Map<String, Object?> params = const {}]) async {
    final q = [for (final e in params.entries) if (e.value != null && e.value != '') '${e.key}=${_q('${e.value}')}'].join('&');
    return mapOf(await call('GET', '$_root/$id/entries?$q'));
  }

  static Future<J> createEvent(J body) async => mapOf(await call('POST', _root, body));
  static Future<void> updateEvent(String id, J body) => call('PATCH', '$_root/$id', body);
  static Future<J> addEntry(String id, J body) async => mapOf(await call('POST', '$_root/$id/entries', body));
  static Future<void> editEntry(String id, Object eid, J body) => call('PATCH', '$_root/$id/entries/$eid', body);
  static Future<J> review(String id, List<Object?> ids, String action, [String? reason]) async =>
      mapOf(await call('POST', '$_root/$id/review', {'ids': ids, 'action': action, if (reason != null) 'reason': reason}));
  static Future<List<J>> addItems(String id, List<J> items, [J extra = const {}]) async => maps(await call('POST', '$_root/$id/items', {'items': items, ...extra}));
  static Future<void> editItem(String id, Object iid, J body) => call('PATCH', '$_root/$id/items/$iid', body);
  static Future<void> removeItem(String id, Object iid) => call('DELETE', '$_root/$id/items/$iid');
  static Future<void> renameGroup(String id, String from, String to) => call('PATCH', '$_root/$id/groups', {'from': from, 'to': to});
  static Future<List<J>> addPledges(String id, List<J> pledges) async => maps(await call('POST', '$_root/$id/pledges', {'pledges': pledges}));
  static Future<void> editPledge(String id, Object pid, J body) => call('PATCH', '$_root/$id/pledges/$pid', body);

  // সুপার অ্যাডমিন: লুকানো, মুছে ফেলা, ফিরিয়ে আনা
  static Future<void> setHidden(String id, bool hidden) => call('PATCH', '$_root/$id/hidden', {'hidden': hidden});
  static Future<void> removeEvent(String id) => call('DELETE', '$_root/$id');
  static Future<void> removeEntry(String id, Object eid) => call('DELETE', '$_root/$id/entries/$eid');
  static Future<void> removePledge(String id, Object pid) => call('DELETE', '$_root/$id/pledges/$pid');
  static Future<List<J>> trash(String id) async => maps(await call('GET', '$_root/$id/trash'));
  static Future<List<J>> trashEvents() async => maps(await call('GET', '$_root/trash'));
  static Future<void> restore(String id, [String kind = 'event', Object? rid]) => call('POST', '$_root/$id/restore', {'kind': kind, if (rid != null) 'rid': rid});
  static Future<void> purge(String id, [String kind = 'event', Object? rid]) => call('POST', '$_root/$id/purge', {'kind': kind, if (rid != null) 'rid': rid});

  // প্রণামী: তহবিল ও প্রণামীর পাতা একই তালিকা
  static Future<J> payPledge(String id, Object pid, J body) async => mapOf(await call('POST', '$_root/$id/pledges/$pid/pay', body));
  static Future<List<J>> unlisted(String id) async => maps(await call('GET', '$_root/$id/unlisted'));
  static Future<J> moveToPronami(String id, Object eid, String pledgeId) async => mapOf(await call('POST', '$_root/$id/entries/$eid/to-pronami', {'pledgeId': pledgeId}));
  static Future<J> pledgeReceipt(String id, Object pid, [Object? pay]) async => mapOf(await call('GET', '$_root/$id/pledges/$pid/receipt${pay == null ? '' : '?pay=$pay'}'));
  static Future<J> pledgePayHolder(String id, Object pid, Object payId, String holder) async => mapOf(await call('PATCH', '$_root/$id/pledges/$pid/payments/$payId', {'holder': holder}));
  static Future<J> openPronami(String id, J body) async => mapOf(await call('POST', '$_root/$id/pronami', body));
  static Future<J> pronamiShow(String id, J body) async => mapOf(await call('PATCH', '$_root/$id/pronami', body));
  static Future<void> unlinkPronami(String id) => call('DELETE', '$_root/$id/pronami');

  // একজনের হাতের টাকার বিবরণী ও ক্যাশ মেলানো
  static Future<J> statement(String id, String holder) async => mapOf(await call('GET', '$_root/$id/statement?holder=${_q(holder)}'));
  static Future<J> cashCheck(String id, J body) async => mapOf(await call('POST', '$_root/$id/cash-checks', body));

  // প্রশ্ন ও জবাব (প্রশ্নকারীর পরিচয় সার্ভার কাউকে পাঠায় না)
  static Future<J> questions(String id) async => mapOf(await call('GET', '$_root/$id/questions'));
  static Future<J> ask(String id, J body) async => mapOf(await call('POST', '$_root/$id/questions', body));
  static Future<J> replyQuestion(String id, String qid, String text) async => mapOf(await call('POST', '$_root/$id/questions/$qid/messages', {'text': text}));
  static Future<J> editQuestion(String id, String qid, J body) async => mapOf(await call('PATCH', '$_root/$id/questions/$qid', body));

  // আয়োজন
  static Future<J> plan(String id) async => mapOf(await call('GET', '$_root/$id/plan'));
  static Future<J> addPlan(String id, J body) async => mapOf(await call('POST', '$_root/$id/plan', body));
  static Future<J> editPlan(String id, Object rid, J body) async => mapOf(await call('PATCH', '$_root/$id/plan/$rid', body));
  static Future<J> planPublic(String id, bool on) async => mapOf(await call('PATCH', '$_root/$id/plan-public', {'on': on}));
}

/// তৈরি ফর্দ পুরো অ্যাপে একবার আনা হয়, ৩০ মিনিট জমা থাকে; কেউ বদলালে [reload]।
class Catalog extends ChangeNotifier {
  Catalog._();

  static final instance = Catalog._();

  J? data;
  Object? error;
  DateTime? _at;
  Future<void>? _busy;

  List<J> get items => maps(data?['items']);
  List<J> get lists => maps(data?['lists']);
  J get can => mapOf(data?['can']);

  /// নাম দেখে স্বাভাবিক একক (নিয়ম আসে সার্ভার থেকে)
  String guessUnit(String name) {
    final rules = data?['unitRules'];
    if (rules is! List) return '';
    for (final r in rules) {
      if (r is! List || r.length < 2) continue;
      try {
        if (RegExp('${r[0]}').hasMatch(name)) return '${r[1]}';
      } on FormatException {
        continue;
      }
    }
    return '';
  }

  void ensure() {
    if (data == null || DateTime.now().difference(_at!) > const Duration(minutes: 30)) reload();
  }

  Future<void> reload() => _busy ??= _load().whenComplete(() => _busy = null);

  Future<void> _load() async {
    try {
      data = await FundApi.catalog();
      _at = DateTime.now();
      error = null;
    } catch (e) {
      error = e;
    }
    notifyListeners();
  }

  @visibleForTesting
  void fill(J value) {
    data = value;
    _at = DateTime.now();
  }
}
