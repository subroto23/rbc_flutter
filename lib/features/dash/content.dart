import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart';
import 'package:rbc_flutter_professional/features/posts/post_api.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:rbc_flutter_professional/ui/html_editor.dart';

/*
 * সংবাদ ও উৎসব: পোস্ট, উৎসব, স্ক্রলিং টাইটেল। কে কোনটি বদলাতে পারবে তা সার্ভার যাচাই করে।
 */

const _adAccount = 'rupashi.bangla.club@gmail.com';
const _eventImage = 'https://i.ibb.co/KD9KhkT/Orange-Elegant-Ugadi-Instagram-Post.jpg';

/// তালিকার এক সারি: ছবি, নাম, এডিট ও মোছা
class ManageRow extends StatelessWidget {
  const ManageRow({super.key, required this.title, this.sub = '', this.image, this.onOpen, this.onEdit, this.onDelete});

  final String title, sub;
  final String? image;
  final VoidCallback? onOpen, onEdit, onDelete;

  @override
  Widget build(BuildContext context) => Padding(
        padding: po(l: 12, r: 4, t: 10, b: 10),
        child: hs([
          ex(Tap(
            onTap: onOpen,
            child: hs([
              if (image != null) ClipRRect(borderRadius: BorderRadius.circular(8), child: SizedBox(width: 80, height: 56, child: FitImage(image))),
              ex(vs([T(title, s: 15, lh: 22, w: 600, max: 2), if (sub.isNotEmpty) T(sub, s: 12, c: C.muted, max: 1)], gap: 2)),
            ], gap: 12),
          )),
          if (onEdit != null) IconBtn(onTap: onEdit, icon: 'edit', iconSize: 16, size: 40, label: 'সম্পাদনা'),
          if (onDelete != null) IconBtn(onTap: onDelete, icon: 'trash', iconSize: 16, size: 40, c: C.danger, label: 'মুছুন'),
        ], gap: 4),
      );
}

/// নিশ্চিত হয়ে মোছা
Future<void> removeItem(String title, String path, Future<void> Function() reload) async {
  if (!await confirmAction(title: 'মুছে ফেলবেন?', text: '"$title" মুছে যাবে।', confirmText: 'হ্যাঁ, মুছুন', danger: true)) return;
  try {
    await call('DELETE', path);
    notifySuccess('মুছে ফেলা হয়েছে');
    await reload();
  } catch (e) {
    notifyError(e);
  }
}

class PostsTab extends StatefulWidget {
  const PostsTab({super.key, required this.go});

  final void Function(String tab) go;

  @override
  State<PostsTab> createState() => _PostsTabState();
}

class _PostsTabState extends State<PostsTab> {
  final _paging = Paging(sort: 'created');

  Future<void> _edit(J p, Future<void> Function() reload) async {
    await openLink(context, '/dashboard/${idOf(p)}');
    await reload();
  }

  @override
  Widget build(BuildContext context) => PagedView(
        paging: _paging,
        load: (p) => call('GET', '/api/news/user/posts?${p.query}'),
        hint: 'শিরোনাম দিয়ে খুঁজুন',
        unit: 'টি পোস্ট',
        empty: 'কোনো পোস্ট পাওয়া যায়নি',
        emptyText: 'আপনি এখনো কোনো পোস্ট করেননি',
        sorts: const [('created', 'যোগ করার সময়', 'পুরনো আগে', 'নতুন আগে'), ('title', 'শিরোনাম', 'অ থেকে হ', 'হ থেকে অ')],
        head: (_, __) => [Head('পোস্টসমূহ', sub: 'আপনার যুক্ত করা সংবাদ ও পোস্ট', actions: [Btn.soft('নতুন পোস্ট', icon: 'plus', iconSize: 16, onTap: () => widget.go('new-post'))])],
        rows: (items, _, reload) => rowsCard([
          for (final p in items)
            () {
              final title = truthy(p['title']) ? str(p['title']) : 'শিরোনামহীন';
              return ManageRow(
                title: title,
                sub: joinParts([dateBn(truthy(p['date']) ? p['date'] : p['createdAt'], Df.dMLy), p['createdBy']]),
                image: str(p['image']),
                onOpen: () => openLink(context, '/post/view/${idOf(p)}'),
                onEdit: () => _edit(p, reload),
                onDelete: () => removeItem(title, '/api/news/${idOf(p)}', reload),
              );
            }(),
        ]),
      );
}

/// শেয়ারের ছবি (১২০০×৬৩০): ছবির নিচে ক্লাবের নাম ও বাণী
Future<File> shareImage(String path, String ad) async {
  final codec = await ui.instantiateImageCodec(await File(path).readAsBytes());
  final img = (await codec.getNextFrame()).image;
  const w = 1200.0, h = 630.0, bar = 80.0, left = w * .2;
  final rec = ui.PictureRecorder(), c = Canvas(rec);
  c.drawRect(const Rect.fromLTWH(0, 0, w, h), Paint()..color = Colors.black);
  final fit = applyBoxFit(BoxFit.contain, Size(img.width.toDouble(), img.height.toDouble()), const Size(w, h - bar));
  c.drawImageRect(img, Alignment.center.inscribe(fit.source, Offset.zero & Size(img.width.toDouble(), img.height.toDouble())), Alignment.center.inscribe(fit.destination, const Rect.fromLTWH(0, 0, w, h - bar)), Paint()..filterQuality = FilterQuality.high);
  c.drawRect(const Rect.fromLTWH(0, h - bar, left, bar), Paint()..color = Colors.white);
  c.drawRect(const Rect.fromLTWH(left, h - bar, w - left, bar), Paint()..color = const Color(0xFFFFFF33));
  void text(String s, double size, Color color, FontWeight weight, Rect box, TextAlign align) {
    final p = TextPainter(text: TextSpan(text: s, style: TextStyle(fontFamily: 'Kalpurush', fontSize: size, color: color, fontWeight: weight)), textDirection: TextDirection.ltr, textAlign: align, maxLines: 1, ellipsis: '…')..layout(minWidth: box.width, maxWidth: box.width);
    p.paint(c, Offset(box.left, box.top + (box.height - p.height) / 2));
    p.dispose();
  }

  text('রূপসী বাংলা ক্লাব', 30, const Color(0xFF004D99), FontWeight.w400, const Rect.fromLTWH(0, h - bar + 8, left, 40), TextAlign.center);
  text('সামাজিক উন্নয়নমূলক সংগঠন', 15, const Color(0xFF003366), FontWeight.w400, const Rect.fromLTWH(0, h - bar + 48, left, 22), TextAlign.center);
  text(ad.trim().isEmpty ? 'চলবো মোরা একসাথে, জয় করবো মানবতাকে' : ad.trim(), 32, Colors.black, FontWeight.w700, const Rect.fromLTWH(left + 30, h - bar, w - left - 80, bar), TextAlign.right);
  final picture = rec.endRecording(), out = await picture.toImage(w.toInt(), h.toInt());
  final bytes = (await out.toByteData(format: ui.ImageByteFormat.png))!;
  for (final x in [img, out]) {
    x.dispose();
  }
  picture.dispose();
  return File('${(await getTemporaryDirectory()).path}/share-${DateTime.now().millisecondsSinceEpoch}.png').writeAsBytes(bytes.buffer.asUint8List());
}

/// নতুন সংবাদ বা আগেরটির সম্পাদনা
class PostEditor extends StatefulWidget {
  const PostEditor({super.key, required this.me, this.post, this.onSaved});

  final Me me;
  final J? post;
  final VoidCallback? onSaved;

  @override
  State<PostEditor> createState() => _PostEditorState();
}

class _PostEditorState extends State<PostEditor> {
  late String _title = str(widget.post?['title']), _details = str(widget.post?['details']);
  String _ad = '', _step = '';
  XFile? _file;
  int _round = 0;

  bool get _new => widget.post == null;

  Future<void> _pick() async {
    try {
      final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 88, maxWidth: 1920, maxHeight: 1920);
      if (f != null && mounted) setState(() => _file = f);
    } catch (e) {
      notifyError(e);
    }
  }

  Future<void> _save() async {
    if (_title.trim().isEmpty) return notifyError('পোস্টের শিরোনাম লিখুন');
    if (emptyHtml(_details)) return notifyError('পোস্টের বিবরণ লিখুন');
    if (_new && _file == null) return notifyError('একটি ছবি যুক্ত করুন');
    final api = PostApi(ApiClient.instance);
    try {
      final body = <String, dynamic>{'title': _title.trim(), 'details': _details};
      if (_file case final file?) {
        setState(() => _step = 'ছবি আপলোড হচ্ছে…');
        final url = body['image'] = await api.uploadImage(file.path);
        try {
          final share = await shareImage(file.path, _ad);
          body['metaImage'] = await api.uploadImage(share.path);
          await share.delete();
        } catch (_) {
          body['metaImage'] = url;
        }
      }
      if (_new) body['createdBy'] = widget.me.name.isEmpty ? 'রূপসী বাংলা ক্লাব' : widget.me.name;
      if (mounted) setState(() => _step = 'সংরক্ষণ হচ্ছে…');
      await (_new ? call('POST', '/api/news/create', body) : call('PUT', '/api/news/update/${idOf(widget.post!)}', {...body, 'id': idOf(widget.post!)}));
      notifySuccess(_new ? 'পোস্ট প্রকাশিত হয়েছে' : 'পোস্ট আপডেট হয়েছে');
      if (!mounted) return;
      setState(() {
        _file = null;
        if (_new) {
          _title = _details = _ad = '';
          _round++;
        }
      });
      widget.onSaved?.call();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _step = '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final old = str(widget.post?['image']);
    return DashBody(children: [
      Head(_new ? 'নতুন পোস্ট' : 'পোস্ট সম্পাদনা', sub: 'শিরোনাম, ছবি ও বিবরণ দিয়ে সংবাদ প্রকাশ করুন'),
      KeyedSubtree(
        key: ValueKey(_round),
        child: formCard([
          field('শিরোনাম', Input(value: _title, maxLength: 200, lines: 2, style: ts(17, w: 600), hint: 'পোস্টের শিরোনাম লিখুন', onChanged: (v) => _title = v)),
          field('বিবরণ', HtmlInput(value: _details, title: 'বিবরণ', hint: 'সংবাদের বিবরণ লিখুন', onChanged: (v) => setState(() => _details = v))),
          field(
            'প্রধান ছবি',
            Tap(
              onTap: _pick,
              label: 'প্রধান ছবি বাছাই করুন',
              child: AspectRatio(
                aspectRatio: 1.6,
                child: _file != null || old.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Stack(fit: StackFit.expand, children: [
                          ColoredBox(color: C.ink.withValues(alpha: .06), child: _file != null ? Image.file(File(_file!.path), fit: BoxFit.contain) : FitImage(old)),
                          Align(alignment: Alignment.bottomCenter, child: box(T('ছবি বদলাতে চাপ দিন', s: 12, w: 600, c: Colors.white, align: TextAlign.center), bg: const Color(0x8C000000), p: pd(8, 8), w: double.infinity)),
                        ]),
                      )
                    : Dashed(r: 12, w: 2, child: Center(child: vs([Center(child: Ic('upload', size: 26, c: C.muted)), T('চাপ দিয়ে ছবি বাছাই করুন', s: 14, c: C.muted, align: TextAlign.center)], gap: 8))),
              ),
            ),
            opt: _new ? null : '(বদলানো ঐচ্ছিক)',
          ),
          if (_new && widget.me.email == _adAccount) field('বিজ্ঞাপনের লেখা (শেয়ার ছবিতে দেখাবে)', Input(value: _ad, hint: 'ঐচ্ছিক', onChanged: (v) => _ad = v)),
          Btn(_step.isNotEmpty ? _step : _new ? 'প্রকাশ করুন' : 'আপডেট করুন', onTap: _save, busy: _step.isNotEmpty, full: true, p: pd(24, 12)),
        ]),
      ),
    ]);
  }
}

/// "/dashboard/<পোস্টের আইডি>": সম্পাদনার পাতা
class PostEditScreen extends StatefulWidget {
  const PostEditScreen({super.key, required this.id});

  final String id;

  @override
  State<PostEditScreen> createState() => _PostEditScreenState();
}

class _PostEditScreenState extends State<PostEditScreen> {
  J? _post;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = mapOf(mapOf(mapOf(await call('GET', '/api/news/${widget.id}'))['payload'])['newsDetails']);
      if (idOf(d) != widget.id) throw 'পোস্টটি পাওয়া যায়নি';
      if (mounted) setState(() => _post = d);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _retry() {
    setState(() => _error = null);
    _load();
  }

  @override
  Widget build(BuildContext context) => WebFrame(
        child: Builder(
          builder: (context) => Column(children: [
            TopBar(title: 'পোস্ট সম্পাদনা', subtitle: 'ড্যাশবোর্ড', onBack: () => Navigator.maybePop(context)),
            ex(WithMe(
              builder: (_, me) => _post != null
                  ? PostEditor(me: me, post: _post)
                  : DashBody(children: [_error == null ? const Loading() : _error is String ? Nothing('$_error') : loadFailed(_error!, _retry)]),
            )),
          ]),
        ),
      );
}

class EventsTab extends StatefulWidget {
  const EventsTab({super.key, required this.go});

  final void Function(String tab) go;

  @override
  State<EventsTab> createState() => _EventsTabState();
}

class _EventsTabState extends State<EventsTab> {
  final _paging = Paging(sort: 'created');

  @override
  Widget build(BuildContext context) => PagedView(
        paging: _paging,
        load: (p) => call('GET', '/events/user/event?${p.query}'),
        hint: 'উৎসবের নাম দিয়ে খুঁজুন',
        unit: 'টি উৎসব',
        empty: 'কোনো উৎসব পাওয়া যায়নি',
        emptyText: 'আপনি এখনো কোনো উৎসব যুক্ত করেননি',
        sorts: const [('created', 'যোগ করার সময়', 'পুরনো আগে', 'নতুন আগে'), ('date', 'উৎসবের তারিখ', 'আগের আগে', 'পরের আগে'), ('title', 'নাম', 'অ থেকে হ', 'হ থেকে অ')],
        head: (_, __) => [Head('উৎসব সমূহ', sub: 'আপনার যুক্ত করা উৎসব ও অনুষ্ঠান', actions: [Btn.soft('নতুন উৎসব', icon: 'plus', iconSize: 16, onTap: () => widget.go('new-event'))])],
        rows: (items, _, reload) => rowsCard([
          for (final e in items)
            () {
              final title = truthy(e['title']) ? str(e['title']) : 'শিরোনামহীন';
              return ManageRow(title: title, sub: joinParts([dateBn(e['date'], Df.dMLy), e['subtitle']]), onDelete: () => removeItem(title, '/events/delete/${idOf(e)}', reload));
            }(),
        ]),
      );
}

class NewEvent extends StatefulWidget {
  const NewEvent({super.key});

  @override
  State<NewEvent> createState() => _NewEventState();
}

class _NewEventState extends State<NewEvent> {
  String _title = '', _sub = '', _date = '';
  bool _push = true, _busy = false;

  Future<void> _save() async {
    final title = _title.trim(), sub = _sub.trim();
    if (title.isEmpty || _date.isEmpty) return notifyError('শিরোনাম ও তারিখ দিন');
    if (_date.compareTo(todayIso()) < 0) return notifyError('আজ বা সামনের কোনো তারিখ দিন');
    setState(() => _busy = true);
    try {
      await call('POST', '/events/create', {'title': title, 'subtitle': sub, 'date': _date});
      var told = true;
      if (_push) {
        try {
          await call('POST', '/api/v1/push/broadcast', {'title': title, 'body': sub, 'image': _eventImage});
        } catch (_) {
          told = false;
        }
      }
      notifySuccess(told ? 'উৎসব যুক্ত হয়েছে' : 'উৎসব যুক্ত হয়েছে, তবে নোটিফিকেশন পাঠানো যায়নি');
      _title = _sub = _date = '';
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => DashBody(children: [
        const Head('উৎসব যুক্ত করুন', sub: 'নতুন উৎসব বা অনুষ্ঠান যুক্ত করুন'),
        formCard([
          field('উৎসবের নাম', Input(value: _title, hint: 'যেমন: দুর্গাপূজা', onChanged: (v) => _title = v)),
          field('সংক্ষিপ্ত বিবরণ', Input(value: _sub, maxLength: 60, hint: 'কোথায় / কোন বাড়িতে অনুষ্ঠান', onChanged: (v) => _sub = v)),
          field('তারিখ', DateInput(value: _date, min: todayIso(), onChanged: (v) => setState(() => _date = v))),
          Check(value: _push, size: 18, label: 'সবাইকে পুশ নোটিফিকেশন পাঠান', onChange: (v) => setState(() => _push = v)),
          saveBtn('উৎসব যুক্ত করুন', _save, busy: _busy),
        ]),
      ]);
}

/// স্ক্রলিং টাইটেল; প্রথমটি প্রণামী পাতার শিরোনাম, তাই মোছা যায় না
class TitlesTab extends StatefulWidget {
  const TitlesTab({super.key, required this.me, required this.go});

  final Me me;
  final void Function(String tab) go;

  @override
  State<TitlesTab> createState() => _TitlesTabState();
}

class _TitlesTabState extends State<TitlesTab> {
  List<J>? _items;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = maps(mapOf(await call('GET', '/title/heading'))['payload']);
      if (mounted) {
        setState(() {
          _items = list;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _edit(J t) async {
    final text = await promptText(title: 'টাইটেল সম্পাদনা', value: str(t['title']), lines: 3, confirmText: 'আপডেট করুন');
    if (text == null || text == str(t['title'])) return;
    try {
      await call('PUT', '/title/heading/update/${idOf(t)}', {'id': idOf(t), 'title': text});
      notifySuccess('টাইটেল আপডেট হয়েছে');
      await _load();
    } catch (e) {
      notifyError(e);
    }
  }

  @override
  Widget build(BuildContext context) => DashBody(onRefresh: _load, children: [
        Head('টাইটেলসমূহ', sub: 'প্রথম টাইটেলটি প্রণামী পেজের শিরোনাম, বাকিগুলো নিচের স্ক্রলিং নিউজে দেখায়।', actions: [if (widget.me.can('titles:create')) Btn.soft('নতুন টাইটেল', icon: 'plus', iconSize: 16, onTap: () => widget.go('new-title'))]),
        if (_items == null)
          _error != null ? loadFailed(_error!, () => _load()) : const Loading()
        else if (_items!.isEmpty)
          const Nothing('এখনো কিছু যুক্ত করা হয়নি')
        else
          rowsCard([
            for (final (i, t) in _items!.indexed)
              ManageRow(
                title: truthy(t['title']) ? str(t['title']) : '—',
                sub: i == 0 ? 'পূজার প্রণামী পেজের শিরোনাম · শুধু এডিট' : 'নিচের স্ক্রলিং নিউজে দেখায়',
                onEdit: widget.me.can('titles:update') ? () => _edit(t) : null,
                onDelete: i > 0 && widget.me.can('titles:delete') ? () => removeItem(str(t['title']), '/title/heading/${idOf(t)}', _load) : null,
              ),
          ]),
      ]);
}

class NewTitle extends StatefulWidget {
  const NewTitle({super.key});

  @override
  State<NewTitle> createState() => _NewTitleState();
}

class _NewTitleState extends State<NewTitle> {
  String _title = '';
  bool _busy = false;

  Future<void> _save() async {
    if (_title.trim().isEmpty) return notifyError('টাইটেল লিখুন');
    setState(() => _busy = true);
    try {
      await call('POST', '/title/heading/create', {'title': _title.trim()});
      notifySuccess('টাইটেল যুক্ত হয়েছে');
      _title = '';
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => DashBody(children: [
        const Head('টাইটেল যুক্ত করুন', sub: 'নিচের স্ক্রলিং নিউজে যে লেখা দেখাবে'),
        formCard([field('টাইটেল', Input(value: _title, lines: 3, hint: 'টাইটেল লিখুন', onChanged: (v) => _title = v)), saveBtn('যুক্ত করুন', _save, busy: _busy)]),
      ]);
}
