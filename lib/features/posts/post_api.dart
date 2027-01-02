import 'dart:convert';
import 'dart:io';

import 'package:rbc_flutter_professional/core/services/api_client.dart';

class PostApi {
  PostApi(this._api);
  final ApiClient _api;

  Future<List<dynamic>> posts() async {
    final res = await _api.get('/api/v1/app-posts');
    return res.data is List ? res.data : [];
  }

  Future<List<dynamic>> userPosts(String token) async {
    final res = await _api.get('/api/v1/app-posts/user/posts', token: token);
    return res.data is List ? res.data : [];
  }

  Future<void> createPost(Map<String, dynamic> payload, String token) async {
    await _api.post('/api/v1/app-posts', data: payload, token: token);
  }

  /// পোলে বাছাই করা বিকল্প, কুইজে প্রতিটি প্রশ্নের উত্তর। ফেরে নতুন ফলসহ { poll } বা { quiz }।
  Future<Map<String, dynamic>> answer(String id, List<int> picks, String token) async {
    final res = await _api.post('/api/v1/app-posts/$id/answer', data: {'picks': picks}, token: token);
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> post(String id, String token) async {
    final res = await _api.get('/api/v1/app-posts/$id', token: token);
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> deletePost(String id, String token) async {
    await _api.delete('/api/v1/app-posts/$id', token: token);
  }

  Future<void> comment(Map<String, dynamic> payload, String token) async {
    await _api.post('/api/v1/app-comment/create-comment', data: payload, token: token);
  }

  Future<void> reaction(Map<String, dynamic> payload, String token) async {
    await _api.post('/api/v1/app-comment/create-reaction', data: payload, token: token);
  }

  /// ছবি সার্ভারের মাধ্যমে রাখা হয়, তাই কোনো চাবি অ্যাপে থাকে না।
  Future<String> uploadImage(String filePath) async {
    final bytes = await File(filePath).readAsBytes();
    final res = await _api.post('/api/v1/uploads/image', data: {'image': base64Encode(bytes)});
    final data = res.data as Map;
    return '${data['displayUrl'] ?? data['url']}';
  }
}
