import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:rbc_flutter_professional/core/services/device_files.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:rbc_flutter_professional/ui/controls.dart';
import 'package:rbc_flutter_professional/ui/feedback.dart';
import 'package:rbc_flutter_professional/ui/layout.dart';
import 'package:share_plus/share_plus.dart';

/*
 * যেকোনো নথি (রশিদ, বিবরণী, রিপোর্ট) ছবি বা PDF করে শেয়ার, নামানো ও প্রিন্ট।
 * বাংলা লেখা ছবি হিসেবে থাকে, তাই কোনো ফোনে বা প্রিন্টারে অক্ষর ভাঙে না।
 */

/// যে অংশটি ছবি হবে; লম্বা নথি টুকরো টুকরো করে তোলা যায়।
class Shot extends SingleChildRenderObjectWidget {
  const Shot({super.key, super.child});

  @override
  RenderShot createRenderObject(BuildContext context) => RenderShot();
}

class RenderShot extends RenderRepaintBoundary {
  bool get ready => layer != null;

  Future<Uint8List> pixels(double top, double height, double ratio) async {
    final image = await (layer! as OffsetLayer).toImage(Rect.fromLTWH(0, top, size.width, height), pixelRatio: ratio);
    try {
      return (await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }
}

/// PDF-এর পাতা: [height] ০ হলে ছবির সমান একটাই লম্বা পাতা (থার্মাল রশিদ, পঞ্জিকা), নইলে কয়েক পাতায় ভাগ।
class PageSize {
  const PageSize(this.width, [this.height = 0, this.margin = 0, this.slice = 0]);

  static const a4 = PageSize(210, 297, 8);
  static const receipt = PageSize(80);

  /// A4 চওড়া, লম্বায় যত লাগে
  static const receiptA4 = PageSize(210);

  /// নথিতে আগে থেকেই পাতা ভাগ করা (প্রতি পাতা ১১২৩px): ঠিক সেই জায়গায় কাটা হয়
  static const pad = PageSize(210, 297, 0, 1123);

  final double width, height, margin, slice;
}

class _Strip {
  _Strip(this.data, this.width, this.rows);

  final Uint8List data;
  final int width, rows;
}

/// RGBA সারিগুলো → PNG-র নিয়মে ছাঁকা RGB সারি (PDF-ও একই নিয়ম বোঝে)
Uint8List _filter(_Strip s) {
  final line = s.width * 3, out = Uint8List((line + 1) * s.rows), src = s.data;
  var o = 0;
  for (var y = 0; y < s.rows; y++) {
    out[o++] = y == 0 ? 0 : 2;
    var p = y * s.width * 4;
    final up = s.width * 4;
    for (var x = 0; x < s.width; x++, p += 4) {
      if (y == 0) {
        out[o] = src[p];
        out[o + 1] = src[p + 1];
        out[o + 2] = src[p + 2];
      } else {
        out[o] = src[p] - src[p - up];
        out[o + 1] = src[p + 1] - src[p - up + 1];
        out[o + 2] = src[p + 2] - src[p - up + 2];
      }
      o += 3;
    }
  }
  return out;
}

Uint8List _pack(_Strip s) => Uint8List.fromList(ZLibCodec(level: 6).encode(_filter(s)));
Uint8List _zip(List<Uint8List> parts) {
  final all = BytesBuilder(copy: false);
  parts.forEach(all.add);
  return Uint8List.fromList(ZLibCodec(level: 6).encode(all.takeBytes()));
}

final _crc = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = c.isOdd ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

Uint8List _png(int width, int height, Uint8List idat) {
  final out = BytesBuilder(copy: false)..add(const [137, 80, 78, 71, 13, 10, 26, 10]);
  void chunk(String type, List<int> data) {
    final body = Uint8List.fromList([...type.codeUnits, ...data]);
    var c = 0xFFFFFFFF;
    for (final b in body) {
      c = _crc[(c ^ b) & 255] ^ (c >> 8);
    }
    out
      ..add((ByteData(4)..setUint32(0, data.length)).buffer.asUint8List())
      ..add(body)
      ..add((ByteData(4)..setUint32(0, c ^ 0xFFFFFFFF)).buffer.asUint8List());
  }

  chunk('IHDR', (ByteData(13)
        ..setUint32(0, width)
        ..setUint32(4, height)
        ..setUint8(8, 8)
        ..setUint8(9, 2))
      .buffer
      .asUint8List());
  chunk('IDAT', idat);
  chunk('IEND', const []);
  return out.takeBytes();
}

/// পাতা ভাঙার জায়গা: নিচের দিক থেকে প্রথম যে সারি পুরো সাদা, যাতে লেখার লাইন মাঝখানে না কাটে।
int _cutAt(Uint8List px, int width, int rows) {
  for (var y = rows - 1; y > rows * .65; y--) {
    var clean = true;
    for (var x = 0; x < width && clean; x += 3) {
      final i = (y * width + x) * 4;
      clean = px[i] >= 235 && px[i + 1] >= 235 && px[i + 2] >= 235;
    }
    if (clean) return y;
  }
  return rows;
}

RenderShot _render(GlobalKey node) {
  final r = node.currentContext?.findRenderObject();
  if (r is! RenderShot || !r.ready) throw const UiError('নথিটি এখনো তৈরি হয়নি');
  return r;
}

Future<Uint8List> shotPng(GlobalKey node, {double from = 0, double? to}) async {
  final r = _render(node);
  final end = math.min(to ?? r.size.height, r.size.height);
  // খুব লম্বা রিপোর্টে ছবির মাপ কমানো হয়, নইলে ফোনের মেমোরিতে ধরে না
  final ratio = end - from > 9000 ? 1.0 : 2.0;
  final width = (r.size.width * ratio).ceil();
  final parts = <Uint8List>[];
  var rows = 0;
  for (var top = from; top < end; top += 1000) {
    final data = await r.pixels(top, math.min(1000, end - top), ratio);
    final n = data.length ~/ (width * 4);
    parts.add(await compute(_filter, _Strip(data, width, n)));
    rows += n;
  }
  return _png(width, rows, await compute(_zip, parts));
}

Future<Uint8List> shotPdf(GlobalKey node, PageSize page) async {
  final r = _render(node);
  const mm = 72 / 25.4, strip = 1000.0;
  final pageW = page.width * mm, margin = page.margin * mm, drawW = pageW - 2 * margin;
  // এক পাতা ১৪৪০০ পয়েন্টের বেশি লম্বা হতে পারে না; খুব লম্বা হলে ছবির ঘনত্ব কমে, পাতা বাড়ে
  final ratio = page.height == 0 && r.size.height > 12000 ? 1.5 : 2.0;
  final width = (r.size.width * ratio).ceil(), scale = drawW / width; // pt প্রতি পিক্সেল
  final tall = page.height == 0, limit = 14000 / scale / ratio;
  final exact = page.slice > 0;
  final slice = tall ? strip : exact ? page.slice : (page.height * mm - 2 * margin) / scale / ratio;
  final pages = <List<({Uint8List data, int rows})>>[];
  var start = 0.0; // এই পাতা যেখান থেকে শুরু
  for (var top = 0.0; top < r.size.height - 1;) {
    final height = math.min(slice, r.size.height - top);
    final last = top + height >= r.size.height - 1, full = tall && top + height + strip - start > limit;
    final px = await r.pixels(top, height, ratio);
    final all = px.length ~/ (width * 4);
    final rows = last || exact || tall && !full ? all : _cutAt(px, width, all);
    final part = (data: await compute(_pack, _Strip(px, width, rows)), rows: rows);
    !tall || top == start ? pages.add([part]) : pages.last.add(part);
    top += rows / ratio;
    if (full) start = top;
  }

  final out = BytesBuilder(copy: false);
  final offsets = <int>[];
  void put(String s) => out.add(Uint8List.fromList(s.codeUnits));
  void obj(String head, [Uint8List? stream]) {
    offsets.add(out.length);
    put('${offsets.length} 0 obj\n$head');
    if (stream != null) {
      put('\nstream\n');
      out.add(stream);
      put('\nendstream');
    }
    put('\nendobj\n');
  }

  String f(double v) => v.toStringAsFixed(2);
  // ১ = ক্যাটালগ, ২ = পাতার তালিকা, তারপর প্রতি পাতায়: পাতা, আঁকার নির্দেশ, ছবির টুকরোগুলো
  put('%PDF-1.4\n%\u00E2\u00E3\u00CF\u00D3\n');
  obj('<< /Type /Catalog /Pages 2 0 R >>');
  final firsts = <int>[];
  for (var i = 0, n = 3; i < pages.length; n += 2 + pages[i].length, i++) {
    firsts.add(n);
  }
  obj('<< /Type /Pages /Kids [${[for (final n in firsts) '$n 0 R'].join(' ')}] /Count ${pages.length} >>');
  for (final (i, parts) in pages.indexed) {
    final n = firsts[i], h = parts.fold(0, (s, p) => s + p.rows) * scale, pageH = tall ? h : page.height * mm;
    var y = pageH - margin;
    final cmds = StringBuffer();
    for (final (k, p) in parts.indexed) {
      y -= p.rows * scale;
      cmds.write('q ${f(drawW)} 0 0 ${f(p.rows * scale)} ${f(margin)} ${f(y)} cm /Im$k Do Q\n');
    }
    final draw = Uint8List.fromList('$cmds'.codeUnits);
    obj('<< /Type /Page /Parent 2 0 R /MediaBox [0 0 ${f(pageW)} ${f(pageH)}] /Resources << /XObject << ${[for (var k = 0; k < parts.length; k++) '/Im$k ${n + 2 + k} 0 R'].join(' ')} >> >> /Contents ${n + 1} 0 R >>');
    obj('<< /Length ${draw.length} >>', draw);
    for (final p in parts) {
      obj(
        '<< /Type /XObject /Subtype /Image /Width $width /Height ${p.rows} /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /FlateDecode '
        '/DecodeParms << /Predictor 15 /Colors 3 /BitsPerComponent 8 /Columns $width >> /Length ${p.data.length} >>',
        p.data,
      );
    }
  }
  final xref = out.length, count = offsets.length + 1;
  put('xref\n0 $count\n0000000000 65535 f \n');
  for (final o in offsets) {
    put('${'$o'.padLeft(10, '0')} 00000 n \n');
  }
  put('trailer\n<< /Size $count /Root 1 0 R >>\nstartxref\n$xref\n%%EOF');
  return out.takeBytes();
}

/// তৈরি JPEG ছবিগুলো → প্রতি পাতায় একটি করে ছবির PDF (মাপ পিক্সেলে)
Uint8List jpegPdf(List<Uint8List> pages, int width, int height) {
  final out = BytesBuilder(copy: false), offsets = <int>[];
  void put(String s) => out.add(Uint8List.fromList(s.codeUnits));
  void obj(String head, [Uint8List? stream]) {
    offsets.add(out.length);
    put('${offsets.length} 0 obj\n$head');
    if (stream != null) {
      put('\nstream\n');
      out.add(stream);
      put('\nendstream');
    }
    put('\nendobj\n');
  }

  final w = (width / 2).round(), h = (height / 2).round();
  put('%PDF-1.4\n%\u00E2\u00E3\u00CF\u00D3\n');
  obj('<< /Type /Catalog /Pages 2 0 R >>');
  obj('<< /Type /Pages /Kids [${[for (var i = 0; i < pages.length; i++) '${3 + i * 3} 0 R'].join(' ')}] /Count ${pages.length} >>');
  for (final (i, jpg) in pages.indexed) {
    final n = 3 + i * 3, draw = Uint8List.fromList('q $w 0 0 $h 0 0 cm /Im0 Do Q'.codeUnits);
    obj('<< /Type /Page /Parent 2 0 R /MediaBox [0 0 $w $h] /Resources << /XObject << /Im0 ${n + 2} 0 R >> >> /Contents ${n + 1} 0 R >>');
    obj('<< /Length ${draw.length} >>', draw);
    obj('<< /Type /XObject /Subtype /Image /Width $width /Height $height /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode /Length ${jpg.length} >>', jpg);
  }
  final xref = out.length, count = offsets.length + 1;
  put('xref\n0 $count\n0000000000 65535 f \n');
  for (final o in offsets) {
    put('${'$o'.padLeft(10, '0')} 00000 n \n');
  }
  put('trailer\n<< /Size $count /Root 1 0 R >>\nstartxref\n$xref\n%%EOF');
  return out.takeBytes();
}

/// এক বোতামের কাজ: png, pdf (নামানো), share-png, share-pdf, print
Future<void> exportShot(String what, GlobalKey node, {required String fileBase, required String title, String? text, PageSize page = PageSize.a4}) async {
  final png = what.endsWith('png'), ext = png ? 'png' : 'pdf', mime = png ? 'image/png' : 'application/pdf';
  final base = fileBase.replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '-').characters.take(90);
  // অনেক অ্যাপ বাংলা নামের ফাইল নেয় না; শেয়ারের জন্য ইংরেজি নাম
  final dir = Directory('${(await getTemporaryDirectory()).path}/export');
  if (dir.existsSync()) await dir.delete(recursive: true);
  await dir.create(recursive: true);
  final files = <(File, String)>[];
  // আগে থেকে পাতা ভাগ করা নথির ছবি পাতাপ্রতি আলাদা
  final count = png && page.slice > 0 ? (_render(node).size.height / page.slice).ceil() : 1;
  for (var i = 0; i < count; i++) {
    final bytes = !png ? await shotPdf(node, page) : count == 1 ? await shotPng(node) : await shotPng(node, from: i * page.slice, to: (i + 1) * page.slice);
    final n = count == 1 ? '' : '-${i + 1}';
    files.add((await File('${dir.path}/rbc-${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}$n.$ext').writeAsBytes(bytes), '$base$n.$ext'));
  }

  Future<void> share() => Share.shareXFiles([for (final (f, _) in files) XFile(f.path, mimeType: mime)], subject: title, text: text);
  if (what == 'print') {
    await DeviceFiles.printPdf(files.first.$1, files.first.$2, page.width, page.height);
  } else if (what.startsWith('share')) {
    await share();
  } else {
    for (final (file, name) in files) {
      if (await DeviceFiles.saveToDownloads(file, name, mime) == null) return share();
    }
    notifySuccess(png ? 'ছবি Downloads-এ নামানো হয়েছে' : 'PDF Downloads-এ নামানো হয়েছে');
  }
}

class ExportBar extends StatefulWidget {
  const ExportBar({super.key, required this.node, required this.fileBase, required this.title, this.enabled = true, this.page = PageSize.a4, this.onDone});

  final GlobalKey node;
  final String fileBase, title;
  final bool enabled;
  final PageSize page;

  /// নথি বের হওয়ার পর (যেমন সার্ভারে কপি রাখা); what: png, pdf, print …
  final void Function(String what)? onDone;

  @override
  State<ExportBar> createState() => _ExportBarState();
}

class _ExportBarState extends State<ExportBar> {
  String _busy = '';

  Future<void> _act(String what) async {
    setState(() => _busy = what);
    try {
      await exportShot(what, widget.node, fileBase: widget.fileBase, title: widget.title, page: widget.page);
      widget.onDone?.call(what);
    } catch (e) {
      notifyError(e, 'ফাইল তৈরি করা যায়নি, আবার চেষ্টা করুন');
    } finally {
      if (mounted) setState(() => _busy = '');
    }
  }

  Widget _btn(String key, String icon, String label, {bool primary = false}) {
    final tap = !widget.enabled || _busy.isNotEmpty ? null : () => _act(key);
    final lead = _busy == key ? const Spin() : null;
    return primary
        ? Btn(label, onTap: tap, icon: lead == null ? icon : null, lead: lead, iconSize: 15, s: 14, p: pd(12, 8))
        : Btn.soft(label, onTap: tap, icon: lead == null ? icon : null, lead: lead, iconSize: 15, s: 14, p: pd(12, 8));
  }

  @override
  Widget build(BuildContext context) => grid([
        _btn('share-png', 'share', 'ছবি শেয়ার', primary: true),
        _btn('share-pdf', 'share', 'PDF শেয়ার'),
        _btn('png', 'image', 'ছবি নামান'),
        _btn('pdf', 'download', 'PDF নামান'),
        _btn('print', 'print', 'প্রিন্ট'),
      ]);
}

/// ছোট ঘুরতে থাকা চিহ্ন
class Spin extends StatelessWidget {
  const Spin({super.key, this.size = 16, this.c});

  final double size;
  final Color? c;

  @override
  Widget build(BuildContext context) => SizedBox.square(dimension: size, child: CircularProgressIndicator(strokeWidth: 2, color: c ?? C.muted));
}
