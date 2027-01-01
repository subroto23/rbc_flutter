import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// ওয়েব পাতা যা যা অ্যাপের কাছে চাইতে পারে।
abstract class SiteBridgeHost {
  /// মূল পাতার বর্তমান ঠিকানা নিজের সাইটের কি না।
  Future<bool> isTrusted();
  Future<void> runJavaScript(String code);

  String? get uid;
  Future<String> webToken();

  /// লগইন পর্দা; সফল হলে true।
  Future<bool> login();
  Future<void> logout();

  /// দৈনিক পঞ্জিকা চালু; অনুমতি না পেলে false।
  Future<bool> enablePanjikaNotify();

  Future<Directory> tempDir();
  Future<void> saveFile(File file, String name, String mime);
  Future<void> shareFile(File file, String mime, String text);
  Future<void> shareText(String text);
  void notice(String text);
  void color(String css);
}

/// পাতা থেকে আসা বার্তা: { id, type, data }। id থাকলে উত্তর যায়।
class SiteBridge {
  SiteBridge(this._host);

  static const maxFileBytes = 80 * 1024 * 1024;

  final SiteBridgeHost _host;
  final Map<String, _Incoming> _files = {};
  Future<void> _queue = Future.value();

  Future<void> handle(String raw) async {
    final Map<String, dynamic> msg;
    try {
      msg = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return;
    }
    if (!await _host.isTrusted()) return;

    final type = '${msg['type']}';
    final data = msg['data'];
    if (type == 'file') {
      // টুকরোগুলো যে ক্রমে আসে সেই ক্রমেই লেখা হয়
      _queue = _queue.then((_) => _file(data)).catchError((Object e) {
        debugPrint('site file: $e');
        _host.notice('ফাইলটি সংরক্ষণ করা যায়নি');
      });
      return _queue;
    }

    final id = '${msg['id'] ?? ''}';
    try {
      final answer = await _answer(type, data);
      if (id.isNotEmpty) await _reply(id, true, answer);
    } catch (e) {
      debugPrint('site $type: $e');
      if (id.isNotEmpty) await _reply(id, false, 'failed');
    }
  }

  Future<Object?> _answer(String type, Object? data) async {
    switch (type) {
      case 'session':
        return {'uid': _host.uid};
      case 'webToken':
        return {'token': await _host.webToken()};
      case 'login':
        if (!await _host.login()) throw StateError('cancelled');
        return true;
      case 'logout':
        await _host.logout();
        return true;
      case 'panjikaNotify':
        if (!await _host.enablePanjikaNotify()) throw StateError('no permission');
        return true;
      case 'share':
        final text = data is Map ? '${data['text'] ?? ''}' : '';
        if (text.isNotEmpty) await _host.shareText(text);
        return true;
      case 'notice':
        _host.notice('$data');
        return true;
      case 'color':
        _host.color('$data');
        return true;
    }
    throw UnsupportedError(type);
  }

  /// উত্তর পৌঁছায় শুধু মূল পাতায়; তার আগে ঠিকানা আবার দেখা হয়, কারণ মাঝে পাতা বদলাতে পারে।
  Future<void> _reply(String id, bool ok, Object? data) async {
    if (!await _host.isTrusted()) return;
    await _host.runJavaScript('window.__rbcReply && window.__rbcReply(${jsonEncode(id)}, $ok, ${jsonEncode(data)});');
  }

  Future<void> _file(Object? raw) async {
    if (raw is! Map) return;
    final key = '${raw['key']}';
    final index = (raw['index'] as num).toInt();
    final total = (raw['total'] as num).toInt();
    if (((raw['size'] as num?) ?? 0) > maxFileBytes) {
      if (index == 0) _host.notice('ফাইলটি অনেক বড়, ব্রাউজার থেকে ডাউনলোড করুন');
      return;
    }

    if (index == 0) {
      final dir = await (await _host.tempDir()).createTemp('site');
      _files[key] = _Incoming(File('${dir.path}/${safeFileName('${raw['name']}', '${raw['mime']}')}'));
    }
    final incoming = _files[key];
    if (incoming == null || incoming.next != index) {
      _files.remove(key);
      throw StateError('file part $index out of order');
    }
    final bytes = base64Decode('${raw['part']}');
    incoming.bytes += bytes.length;
    if (incoming.bytes > maxFileBytes) {
      _files.remove(key);
      throw StateError('file too large');
    }
    await incoming.file.writeAsBytes(bytes, mode: FileMode.append);
    incoming.next++;
    if (incoming.next < total) return;

    _files.remove(key);
    final mime = '${raw['mime'] ?? ''}'.split(';').first;
    final type = mime.isEmpty ? 'application/octet-stream' : mime;
    if (raw['share'] == true) {
      await _host.shareFile(incoming.file, type, '${raw['text'] ?? ''}');
    } else {
      await _host.saveFile(incoming.file, incoming.file.uri.pathSegments.last, type);
    }
  }
}

class _Incoming {
  _Incoming(this.file);
  final File file;
  int next = 0;
  int bytes = 0;
}

const _extensions = {
  'application/pdf': 'pdf',
  'image/png': 'png',
  'image/jpeg': 'jpg',
  'text/html': 'html',
  'text/csv': 'csv',
  'application/zip': 'zip',
};

/// ফাইলের নাম থেকে পথ ও নিষিদ্ধ চিহ্ন বাদ; বাংলা নাম থাকে।
String safeFileName(String name, String mime) {
  var clean = name.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  clean = clean.replaceFirst(RegExp(r'^\.+'), '');
  if (clean.isEmpty) clean = 'rbc';
  final ext = _extensions[mime.split(';').first];
  final dot = clean.lastIndexOf('.');
  final hasExt = dot > 0 && RegExp(r'^[A-Za-z0-9]{1,5}$').hasMatch(clean.substring(dot + 1));
  var base = hasExt ? clean.substring(0, dot) : clean;
  final end = hasExt ? clean.substring(dot) : (ext == null ? '' : '.$ext');
  // ফাইল সিস্টেমের সীমা ২৫৫ বাইট; বাংলা অক্ষর ৩ বাইট
  while (utf8.encode(base).length > 200) {
    base = base.substring(0, base.length - 1);
  }
  return '$base$end';
}
