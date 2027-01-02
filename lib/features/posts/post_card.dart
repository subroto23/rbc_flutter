import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/config/app_config.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/posts/comments_sheet.dart';
import 'package:rbc_flutter_professional/features/posts/link_card.dart';
import 'package:rbc_flutter_professional/features/posts/post_api.dart';
import 'package:rbc_flutter_professional/features/posts/post_poll.dart';
import 'package:rbc_flutter_professional/shared/widgets/app_network_image.dart';
import 'package:rbc_flutter_professional/ui/photo.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:share_plus/share_plus.dart';

/// ভাঁজ করা পোস্টে যতটুকু দেখা যায়: ৫ লাইন বা ২২০ অক্ষর (যুক্তাক্ষর মাঝখানে ভাঙে না)
String shortPost(String text) => text.split('\n').take(5).join('\n').characters.take(220).toString().trim();

/// একটি পোস্ট: লেখা, পোল/কুইজ, ছবি, লিংক, তারপর লাইক, কমেন্ট, শেয়ার।
/// লাইক ও কমেন্ট [post]-এর ভেতরেই বদলায়, তাই স্ক্রল করে ফিরলেও ঠিক থাকে, তালিকা আবার আনতে হয় না।
class PostCard extends StatefulWidget {
  const PostCard({super.key, required this.post, this.canDelete = false, this.onChanged, this.whole = false, this.openComment = false});

  final Map<String, dynamic> post;
  final bool canDelete;

  /// পোস্ট মোছা হলে
  final VoidCallback? onChanged;

  /// নিজের পাতায়: লেখা ভাঁজ হয় না
  final bool whole;

  /// খোলার সাথে সাথে কমেন্ট দেখানো (বিজ্ঞপ্তি থেকে এলে)
  final bool openComment;

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  bool _open = false, _liking = false, _deleting = false, _deleted = false;

  Map<String, dynamic> get post => widget.post;
  List<dynamic> get _likes => post['likes'] is List ? post['likes'] as List : const [];
  int get _comments => post['comments'] is List ? (post['comments'] as List).length : 0;

  @override
  void initState() {
    super.initState();
    if (widget.openComment) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _showComments() : null);
  }

  @override
  void didUpdateWidget(PostCard old) {
    super.didUpdateWidget(old);
    if (old.post['_id'] != post['_id']) _open = _liking = _deleting = _deleted = false;
  }

  void _showComments() => openComments(context, post, () {
        if (mounted) setState(() {});
      });

  Future<void> _like() async {
    final user = context.read<AuthController>().user;
    if (_liking) return;
    if (user == null) {
      notifyError('লাইক দিতে আগে লগইন করুন');
      return;
    }
    final target = post, before = _likes;
    setState(() {
      target['likes'] = before.contains(user.email) ? [for (final x in before) if (x != user.email) x] : [...before, user.email];
      _liking = true;
    });
    try {
      await PostApi(ApiClient.instance).reaction({'postId': target['_id'], 'email': user.email}, user.token);
    } catch (e) {
      target['likes'] = before;
      if (mounted) notifyError(e);
    } finally {
      if (mounted) setState(() => _liking = false);
    }
  }

  void _share() {
    final text = shortPost(postText(post['post']));
    Share.share([if (text.isNotEmpty) text, '${AppConfig.websiteUrl}/post/${post['_id']}'].join('\n\n'));
  }

  Future<void> _delete() async {
    final user = context.read<AuthController>().user;
    if (user == null || _deleting || !await confirmAction(title: 'পোস্টটি মুছবেন?', text: 'মুছলে আর ফেরত আনা যাবে না।', confirmText: 'হ্যাঁ, মুছুন')) return;
    if (!mounted) return;
    setState(() => _deleting = true);
    try {
      await PostApi(ApiClient.instance).deletePost('${post['_id']}', user.token);
      if (!mounted) return;
      setState(() => _deleted = true);
      widget.onChanged?.call();
    } catch (e) {
      if (mounted) notifyError(e);
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_deleted) return const SizedBox.shrink();
    final user = context.watch<AuthController>().user;
    // সার্ভারের নিয়মেই: অ্যাডমিন ও মডারেটর যেকোনো পোস্ট সরাতে পারেন
    final canDelete = widget.canDelete || const ['admin', 'moderator'].contains(user?.role) || user != null && post['email'] == user.email;
    final liked = user != null && _likes.contains(user.email);
    final written = postText(post['post']), image = str(post['image']).trim(), link = firstLink(written);
    final text = link == null ? written : withoutCardLink(written), short = shortPost(text);
    final long = !widget.whole && short.length < text.length - 20;
    final name = str(post['creatorName']).isEmpty ? 'সদস্য' : str(post['creatorName']);

    return box(
      vs([
        Padding(
          padding: po(l: 14, r: canDelete ? 4 : 14, t: 12),
          child: hs([
            TapPhoto(bigPhoto(post['creatorImage']), child: AppNetworkAvatar(url: str(post['creatorImage']), size: 42)),
            ex(vs([
              T(name, s: 15, lh: 21, w: 600, max: 1),
              T(ago(post['date']), s: 13, lh: 18, c: C.muted),
            ])),
            if (canDelete)
              PopupMenuButton<int>(
                enabled: !_deleting,
                tooltip: 'আরও',
                color: C.surface,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: C.line)),
                icon: Icon(Icons.more_horiz_rounded, color: C.muted),
                onSelected: (_) => _delete(),
                itemBuilder: (_) => [PopupMenuItem(value: 0, child: hs([Ic('trash', size: 18, c: C.danger), T('পোস্ট মুছুন', s: 15, c: C.danger)], gap: 10, min: true))],
              ),
          ], gap: 10),
        ),
        if (text.isNotEmpty)
          Padding(
            padding: po(l: 14, r: 14, t: 10),
            child: vs([
              LinkText(long && !_open ? '$short…' : text, style: ts(16, lh: 24.5)),
              if (long) Tap(onTap: () => setState(() => _open = !_open), child: Padding(padding: pd(0, 4), child: T(_open ? 'কম দেখুন' : 'আরও পড়ুন', s: 14, lh: 20, w: 600, c: C.muted))),
            ], x: left),
          ),
        if (post['poll'] is Map || post['quiz'] is Map) Padding(padding: po(l: 14, r: 14, t: 12), child: PostPoll(post: post)),
        if (image.isNotEmpty) Padding(padding: po(t: 12), child: WholePhoto(image)),
        if (link != null) Padding(padding: po(l: 14, r: 14, t: 12), child: LinkCard(link, small: image.isNotEmpty)),
        if (_likes.isNotEmpty || _comments > 0)
          Padding(
            padding: po(l: 14, r: 14, t: 10),
            child: hs([
              ex(T(_likes.isEmpty ? '' : '${bn(_likes.length)} জন লাইক করেছেন', s: 13, lh: 20, c: C.muted)),
              if (_comments > 0) Tap(onTap: _showComments, child: T('${bn(_comments)}টি কমেন্ট', s: 13, lh: 20, c: C.muted)),
            ], gap: 12),
          ),
        box(
          hs([
            _act(liked ? Icons.thumb_up_alt_rounded : Icons.thumb_up_alt_outlined, 'লাইক', _like, on: liked),
            _act(Icons.chat_bubble_outline_rounded, 'কমেন্ট', _showComments),
            _act(Icons.share_outlined, 'শেয়ার', _share),
          ]),
          mg: po(l: 14, r: 14, t: 10),
          p: pd(0, 2),
          border: topLine(),
        ),
      ]),
      mg: po(b: 12),
      bg: RbcColors.sheet,
      bd: C.line,
      r: 12,
      clip: true,
    );
  }

  Widget _act(IconData icon, String label, VoidCallback onTap, {bool on = false}) => ex(Tap(
        onTap: onTap,
        label: label,
        child: SizedBox(
          height: 44,
          child: hs([
            Icon(icon, size: 20, color: on ? C.brand : C.muted),
            T(label, s: 14, lh: 20, w: on ? 600 : 500, c: on ? C.brand : C.muted),
          ], gap: 7, m: MainAxisAlignment.center),
        ),
      ));
}
