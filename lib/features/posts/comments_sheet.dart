import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/posts/link_card.dart';
import 'package:rbc_flutter_professional/features/posts/post_api.dart';
import 'package:rbc_flutter_professional/shared/widgets/app_network_image.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';

/// সার্ভারে নতুন লাইন '\n' অক্ষরে রাখা
String postText(Object? v) => '${v ?? ''}'.replaceAll(r'\n', '\n').trim();

/// "৫ মিনিট আগে", "গতকাল", পুরনো হলে তারিখ
String ago(Object? when) {
  final t = parseWhen(when);
  if (t == null) return '';
  final now = dhaka(uiNow()), gap = now.difference(t);
  if (gap.inMinutes < 1) return 'এইমাত্র';
  if (gap.inMinutes < 60) return '${bn(gap.inMinutes)} মিনিট আগে';
  if (gap.inHours < 12 || (gap.inHours < 24 && now.day == t.day)) return '${bn(gap.inHours)} ঘণ্টা আগে';
  final days = DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(t.year, t.month, t.day)).inDays;
  if (days == 1) return 'গতকাল ${dateBn(when, Df.hm)}';
  return dateBn(when, t.year == now.year ? Df.dML : Df.dMLy);
}

/// একটি পোস্টের সব কমেন্ট, নিচ থেকে ওঠা শিটে। [post]-এর comments এখানেই বদলায়, [onChange] কার্ডকে জানায়।
Future<void> openComments(BuildContext context, Map<String, dynamic> post, VoidCallback onChange) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: C.surface,
      clipBehavior: Clip.antiAlias,
      constraints: const BoxConstraints(maxWidth: 640),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => CommentsSheet(post, onChange),
    );

class CommentsSheet extends StatefulWidget {
  const CommentsSheet(this.post, this.onChange, {super.key});

  final Map<String, dynamic> post;
  final VoidCallback onChange;

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final _text = TextEditingController(), _scroll = ScrollController();
  bool _sending = false;
  String? _removing;

  List<J> get _all => maps(widget.post['comments']);

  void _put(Object? comments) {
    widget.post['comments'] = comments;
    widget.onChange();
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _fresh();
  }

  /// তালিকা কিছুক্ষণ আগের হতে পারে; অন্যদের নতুন কমেন্ট এখনই আনা
  Future<void> _fresh() async {
    try {
      final now = await PostApi(ApiClient.instance).post('${widget.post['_id']}');
      if (mounted && !_sending && _removing == null) _put(now['comments']);
    } catch (e) {
      debugPrint('comments: $e');
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final user = context.read<AuthController>().user, text = _text.text.trim();
    if (text.isEmpty || _sending) return;
    if (user == null) {
      notifyError('কমেন্ট করতে আগে লগইন করুন');
      return;
    }
    setState(() => _sending = true);
    final data = {'postId': widget.post['_id'], 'comments': text.replaceAll('\n', r'\n'), 'email': user.email, 'name': user.name, 'photo': user.photo};
    try {
      final saved = await PostApi(ApiClient.instance).comment(data, user.token);
      _put([saved ?? {...data, 'date': DateTime.now().toUtc().toIso8601String()}, ..._all]);
      if (!mounted) return;
      _text.clear();
      if (_scroll.hasClients) _scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    } catch (e) {
      // লেখাটি ঘরেই থাকে, আবার পাঠানো যায়
      if (mounted) notifyError(e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _remove(String id) async {
    final user = context.read<AuthController>().user;
    if (user == null || _removing != null || !await confirmAction(title: 'কমেন্টটি মুছবেন?', confirmText: 'হ্যাঁ, মুছুন')) return;
    if (!mounted) return;
    setState(() => _removing = id);
    try {
      await PostApi(ApiClient.instance).deleteComment('${widget.post['_id']}', id, user.token);
      _put([for (final c in _all) if (c['id'] != id) c]);
    } catch (e) {
      if (mounted) notifyError(e);
    } finally {
      if (mounted) setState(() => _removing = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user, all = _all, media = MediaQuery.of(context);
    final staff = const ['admin', 'moderator'].contains(user?.role);
    return Padding(
      padding: po(b: media.viewInsets.bottom),
      child: SizedBox(
        height: (media.size.height - media.viewInsets.bottom) * (media.viewInsets.bottom > 0 ? .9 : .82),
        child: Column(children: [
          box(null, w: 36, h: 4, r: 4, bg: C.line, mg: po(t: 8)),
          box(
            hs([
              ex(T(all.isEmpty ? 'কমেন্ট' : 'কমেন্ট ${bn(all.length)}', s: 17, lh: 24, w: 700)),
              IconBtn(onTap: () => Navigator.pop(context), icon: 'close', iconSize: 20, size: 44, label: 'বন্ধ করুন'),
            ]),
            p: po(l: 16, r: 6),
            border: bottomLine(),
          ),
          Expanded(
            child: all.isEmpty
                ? Center(child: Padding(padding: pa(24), child: T('এখনো কোনো কমেন্ট নেই', s: 15, c: C.muted, align: TextAlign.center)))
                : ListView.builder(
                    controller: _scroll,
                    padding: pd(16, 14),
                    itemCount: all.length,
                    itemBuilder: (_, i) {
                      final c = all[i], id = str(c['id']);
                      final mine = id.isNotEmpty && (staff || user != null && c['email'] == user.email);
                      return CommentRow(c, onRemove: mine && _removing == null ? () => _remove(id) : null, faded: id.isNotEmpty && id == _removing);
                    },
                  ),
          ),
          box(
            SafeArea(
              top: false,
              child: hs([
                Padding(padding: po(b: 3), child: AppNetworkAvatar(url: user?.photo ?? '', size: 36)),
                ex(TextField(
                  controller: _text,
                  minLines: 1,
                  maxLines: 5,
                  maxLength: 2000,
                  textCapitalization: TextCapitalization.sentences,
                  style: ts(15, lh: 21),
                  cursorColor: C.brand,
                  decoration: InputDecoration(
                    hintText: 'কমেন্ট লিখুন',
                    hintStyle: ts(15, lh: 21, c: C.muted),
                    counterText: '',
                    isDense: true,
                    filled: true,
                    fillColor: C.surface2,
                    contentPadding: pd(14, 10),
                    border: _edge(C.line),
                    enabledBorder: _edge(C.line),
                    focusedBorder: _edge(C.brand),
                  ),
                )),
                ValueListenableBuilder(
                  valueListenable: _text,
                  builder: (_, v, __) => Tap(
                    onTap: _sending || v.text.trim().isEmpty ? null : _send,
                    label: 'পাঠান',
                    child: SizedBox.square(
                      dimension: 42,
                      child: Center(
                        child: _sending
                            ? SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: C.brand))
                            : Icon(Icons.send_rounded, size: 23, color: v.text.trim().isEmpty ? C.muted.withValues(alpha: .5) : C.brand),
                      ),
                    ),
                  ),
                ),
              ], gap: 8, x: CrossAxisAlignment.end),
            ),
            bg: C.surface,
            border: topLine(),
            p: po(l: 12, r: 6, t: 8, b: 8),
          ),
        ]),
      ),
    );
  }

  static OutlineInputBorder _edge(Color c) => OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: c));
}

class CommentRow extends StatelessWidget {
  const CommentRow(this.c, {super.key, this.onRemove, this.faded = false});

  final J c;
  final VoidCallback? onRemove;
  final bool faded;

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: faded ? .4 : 1,
        child: Padding(
          padding: po(b: 18),
          child: hs([
            AppNetworkAvatar(url: str(c['photo']), size: 36),
            ex(vs([
              hs([
                fx(T(str(c['name']).isEmpty ? 'সদস্য' : str(c['name']), s: 14, lh: 20, w: 600, max: 1)),
                if (truthy(c['date'])) T(ago(c['date']), s: 12, lh: 20, c: C.muted),
              ], gap: 8),
              LinkText(postText(c['comments']), style: ts(15, lh: 22)),
              if (onRemove != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Tap(onTap: onRemove, label: 'কমেন্ট মুছুন', child: Padding(padding: po(t: 4, r: 12, b: 4), child: T('মুছুন', s: 13, lh: 18, w: 500, c: C.muted))),
                ),
            ], gap: 1)),
          ], gap: 10, x: top),
        ),
      );
}
