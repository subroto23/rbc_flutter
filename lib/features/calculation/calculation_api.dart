import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/utils/data_parser.dart';

class CalculationApi {
  CalculationApi(this._api);
  final ApiClient _api;

  Future<List<dynamic>> earns([String search = '']) async {
    final res = await _api.get('/api/v1/earns?search=$search');
    return res.data is List ? res.data : [];
  }

  Future<List<dynamic>> spends([String search = '']) async {
    final res = await _api.get('/api/v1/spends?search=$search');
    return res.data is List ? res.data : [];
  }

  Future<List<dynamic>> userMonthCada(String token) async {
    final res = await _api.get('/api/month/cada/', token: token);
    return DataParser.asList(res.data, key: 'payment');
  }

  Future<List<dynamic>> adminMonthCada() async {
    final res = await _api.get('/api/month/cada/admin');
    return res.data is List ? res.data : [];
  }

  Future<List<dynamic>> dues() async {
    final res = await _api.get('/due/details');
    return DataParser.asList(res.data, key: 'payload');
  }

  /// [campaign] ফাঁকা হলে চলতি পূজার তালিকা
  Future<List<dynamic>> pujaPronami([String campaign = '']) async {
    final res = await _api.get('/cada/details${campaign.isEmpty ? '' : '?campaign=$campaign'}');
    return DataParser.asList(res.data, key: 'payload');
  }

  /// প্রতিটি পূজার প্রণামীর তালিকা: [{_id, title, current}]
  Future<List<Map<String, dynamic>>> pronamiLists() async {
    final res = await _api.get('/cada/campaigns');
    return [for (final c in DataParser.asList(res.data, key: 'payload')) if (c is Map) DataParser.safeMap(c)];
  }

  Future<List<dynamic>> pujaParbon() async {
    final res = await _api.get('/puja/parbon');
    return res.data is List ? res.data : [];
  }
}
