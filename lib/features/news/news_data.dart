import 'package:dio/dio.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/ui/format.dart';

typedef NewsPageData = ({List<J> items, int total});

/// ক্লাবের সংবাদ (ওয়েবের সংবাদ পাতার একই সার্ভার-পথ)
class NewsApi {
  NewsApi._();

  static const perPage = 12;

  static Future<NewsPageData> list({int skip = 0, int limit = perPage, String q = ''}) async {
    final Response<dynamic> r;
    try {
      r = await ApiClient.instance.get('/api/news/list?skip=$skip&limit=$limit${q.isEmpty ? '' : '&q=${Uri.encodeQueryComponent(q)}'}');
    } on DioException catch (e) {
      // পুরনো সার্ভারে হালকা তালিকা নেই
      if (e.response?.statusCode != 404 && e.response?.statusCode != 400) rethrow;
      return _old(skip, limit, q);
    }
    final p = mapOf(mapOf(r.data)['payload']);
    if (p['items'] is! List) return _old(skip, limit, q);
    return (items: [for (final n in maps(p['items'])) if (n['_id'] != null) n], total: numOf(p['total']).toInt());
  }

  static Future<NewsPageData> _old(int skip, int limit, String q) async {
    final r = await ApiClient.instance.get('/api/news/view');
    final words = q.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final all = [
      for (final n in maps(mapOf(mapOf(r.data)['payload'])['allNews']))
        if (words.every((w) => '${n['title']} ${n['details']}'.toLowerCase().contains(w))) n,
    ]..sort((a, b) => (newsTime(b) ?? DateTime(1970)).compareTo(newsTime(a) ?? DateTime(1970)));
    return (items: all.skip(skip).take(limit).toList(), total: all.length);
  }

  static Future<J> one(String id) async {
    final r = await ApiClient.instance.get('/api/news/${Uri.encodeComponent(id)}');
    return mapOf(mapOf(mapOf(r.data)['payload'])['newsDetails']);
  }
}

DateTime? newsTime(J n) => parseWhen(truthy(n['date']) ? n['date'] : n['createdAt']);

/// "১২ অক্টোবর ২০২৬"
String newsDate(J n) {
  final t = newsTime(n);
  return t == null ? '' : dateBn(isoDay(t), Df.dMLy).replaceFirst(',', '');
}

const _entities = {'&nbsp;': ' ', '&amp;': '&', '&quot;': '"', '&#39;': "'", '&apos;': "'", '&lt;': '<', '&gt;': '>'};

/// সংরক্ষিত HTML থেকে শুধু লেখা
String plainText(Object? html, [int max = 160]) {
  var text = '${html ?? ''}'.replaceAll(RegExp(r'<style[\s\S]*?</style>|<script[\s\S]*?</script>', caseSensitive: false), ' ').replaceAll(RegExp('<[^>]+>'), ' ');
  _entities.forEach((k, v) => text = text.replaceAll(k, v));
  text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  return text.length > max ? '${text.substring(0, max).trimRight()}…' : text;
}

/// 1 … 4 5 [6] 7 8 … 20; ফাঁক হলে 0
List<int> pagerList(int page, int pages) {
  final shown = {1, pages, page - 1, page, page + 1}.where((n) => n >= 1 && n <= pages).toList()..sort();
  final out = <int>[];
  for (final (i, n) in shown.indexed) {
    final gap = i == 0 ? 0 : n - shown[i - 1];
    if (gap == 2) out.add(n - 1);
    if (gap > 2) out.add(0);
    out.add(n);
  }
  return out;
}
