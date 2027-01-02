import 'package:rbc_flutter_professional/ui/colors.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/home/home_api.dart';
import 'package:rbc_flutter_professional/features/home/widgets/banner_carousel.dart';
import 'package:rbc_flutter_professional/features/posts/ask_editor.dart';
import 'package:rbc_flutter_professional/features/posts/link_card.dart';
import 'package:rbc_flutter_professional/features/posts/post_api.dart';
import 'package:rbc_flutter_professional/shared/widgets/app_network_image.dart';

class AddPostScreen extends StatefulWidget {
  const AddPostScreen({super.key});

  @override
  State<AddPostScreen> createState() => _AddPostScreenState();
}

class _AddPostScreenState extends State<AddPostScreen> {
  final TextEditingController text = TextEditingController();

  late final Future<List<dynamic>> bannerFuture;

  XFile? image;
  AskDraft? ask;
  bool busy = false;
  bool _posted = false;

  @override
  void initState() {
    super.initState();
    bannerFuture = HomeApi(ApiClient.instance).bottomBanners();
    _takeLost();
  }

  @override
  void dispose() {
    text.dispose();
    ask?.dispose();
    super.dispose();
  }

  bool get canPost => text.text.trim().isNotEmpty || image != null || ask != null;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user;

    return PopScope(
      canPop: ask == null || _posted,
      onPopInvokedWithResult: (done, _) {
        if (!done && !busy) _leave();
      },
      child: Scaffold(
      backgroundColor: RbcColors.page,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('পোস্ট তৈরি করুন'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            Container(
              decoration: BoxDecoration(
                color: RbcColors.sheet,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: C.line,
                ),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: RbcColors.accent,
                              width: 2,
                            ),
                          ),
                          child: AppNetworkAvatar(
                            url: user?.photo ?? '',
                            size: 50,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.name ?? 'RBC User',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: RbcColors.primary,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Row(
                                children: [
                                  Icon(
                                    Icons.public_rounded,
                                    size: 15,
                                    color: RbcColors.primary.withOpacity(.55),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'পাবলিক পোস্ট',
                                    style: TextStyle(
                                      color: RbcColors.primary.withOpacity(.55),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  Divider(
                    height: 1,
                    color: C.line,
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                    child: TextField(
                      controller: text,
                      minLines: 4,
                      maxLines: 12,
                      textInputAction: TextInputAction.newline,
                      onChanged: (_) => setState(() {}),
                      style: TextStyle(
                        color: RbcColors.primary,
                        fontSize: 17,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        hintText: 'আপনার মনের কথা লিখুন...',
                        hintStyle: TextStyle(
                          color: RbcColors.primary.withOpacity(.35),
                          fontWeight: FontWeight.w600,
                          fontSize: 17,
                        ),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),

                  if (firstLink(text.text) case final link?)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                      child: LinkCard(link, small: true, typing: true),
                    ),

                  if (image != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                      child: Stack(
                        children: [
                          Container(
                            height: 280,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: lit(0xFFF0F2F5),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: C.line,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.file(
                              File(image!.path),
                              fit: BoxFit.contain,
                            ),
                          ),
                          Positioned(
                            top: 12,
                            right: 12,
                            child: InkWell(
                              onTap: busy
                                  ? null
                                  : () {
                                      setState(() => image = null);
                                    },
                              borderRadius: BorderRadius.circular(100),
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(.55),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withOpacity(.35),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  if (ask case final draft?) AskEditor(key: ObjectKey(draft), draft: draft, enabled: !busy, onRemove: () => _setAsk(null)),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: lit(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: C.line,
                        ),
                      ),
                      child: Row(
                        children: [
                          for (final (icon, label, on, tap) in [
                            (Icons.photo_library_outlined, 'গ্যালারী', false, () => _pick(ImageSource.gallery)),
                            (Icons.photo_camera_outlined, 'ক্যামেরা', false, () => _pick(ImageSource.camera)),
                            (Icons.link_rounded, 'লিংক', false, _addLink),
                            (Icons.bar_chart_rounded, 'পোল', ask?.quiz == false, () => _setAsk(AskDraft(quiz: false))),
                            (Icons.quiz_outlined, 'কুইজ', ask?.quiz == true, () => _setAsk(AskDraft(quiz: true))),
                          ])
                            Expanded(child: _ComposerAction(icon: icon, label: label, on: on, onTap: busy ? null : tap)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            _PostRulesCard(
              canPost: canPost,
              busy: busy,
              onPost: _submit,
            ),

            const SizedBox(height: 22),

            BannerCarousel(
              future: bannerFuture,
              height: 110,
              borderRadius: 24,
            ),
          ],
        ),
      ),
      ),
    );
  }

  Future<bool> _sure(String title, String body, String yes) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('না')),
            TextButton(onPressed: () => Navigator.pop(c, true), child: Text(yes)),
          ],
        ),
      ) ??
      false;

  Future<void> _leave() async {
    if (!ask!.touched || await _sure('পোস্ট না করে বের হবেন?', 'যা লিখেছেন তা মুছে যাবে।', 'বের হই')) {
      if (!mounted) return;
      setState(() => _posted = true);
      // canPop বদলটি আঁকা হওয়ার পর
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });
    }
  }

  /// ঠিকানাটি লেখার শেষে নিজের একটি লাইনে বসে; ছবি থাকলে ছবিও থাকে
  Future<void> _addLink() async {
    final link = await showDialog<String>(context: context, builder: (_) => const _LinkDialog());
    if (link == null || !mounted) return;
    final before = text.text.trimRight();
    setState(() => text.text = before.isEmpty ? link : '$before\n$link');
  }

  /// পোল বা কুইজ খোলা; লেখা শুরু হয়ে থাকলে বদলানো বা বাদ দেওয়ার আগে জিজ্ঞেস করে
  Future<void> _setAsk(AskDraft? next) async {
    final old = ask;
    if (next != null && old?.quiz == next.quiz) return next.dispose();
    if (old != null && old.touched) {
      final ok = await _sure(old.quiz ? 'কুইজটি বাদ দেবেন?' : 'পোলটি বাদ দেবেন?', 'যা লিখেছেন তা মুছে যাবে।', 'বাদ দিন');
      if (!ok || !mounted) return next?.dispose();
    }
    setState(() => ask = next);
    if (old != null) WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  /// কম মেমোরির ফোনে ক্যামেরা খুললে Android অ্যাপটি বন্ধ করে দিতে পারে; তোলা ছবিটি তখন এখানে ফেরত আসে
  Future<void> _takeLost() async {
    try {
      final lost = await ImagePicker().retrieveLostData();
      if (mounted && image == null && lost.file != null) setState(() => image = lost.file);
    } catch (_) {
      // ফেরত আসার কিছু নেই
    }
  }

  Future<void> _pick(ImageSource source) async {
    if (busy) return;

    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1920,
      );

      if (picked != null && mounted) {
        setState(() => image = picked);
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ApiClient.messageFrom(e)),
        ),
      );
    }
  }

  Future<void> _submit() async {
    final user = context.read<AuthController>().user;
    if (user == null) return;

    final postText = text.text.trim();

    if (ask?.problem case final problem?) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(problem)));
      return;
    }

    if (postText.isEmpty && image == null && ask == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('পোস্ট করার জন্য কিছু লিখুন অথবা একটি ছবি যোগ করুন'),
        ),
      );
      return;
    }

    setState(() => busy = true);

    try {
      final api = PostApi(ApiClient.instance);

      String? imageUrl;

      if (image != null) {
        imageUrl = await api.uploadImage(image!.path);
      }

      await api.createPost({
        'post': postText.replaceAll('\n', r'\n'),
        'image': imageUrl,
        'creatorName': user.name,
        'creatorImage': user.photo,
        ...?ask?.payload,
      }, user.token);

      if (!mounted) return;

      setState(() => _posted = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context, true);
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ApiClient.messageFrom(e)),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }
}

/// "rbcweb.site/app" → "https://rbcweb.site/app"; ঠিকানা না হলে null
String? webAddress(String typed) {
  final t = typed.trim();
  if (t.isEmpty || t.contains(RegExp(r'\s'))) return null;
  final uri = Uri.tryParse(t.contains('://') ? t : 'https://$t');
  final ok = uri != null && (uri.scheme == 'https' || uri.scheme == 'http') && uri.userInfo.isEmpty && RegExp(r'^[^.]+(\.[^.]+)+$').hasMatch(uri.host);
  return ok ? '$uri' : null;
}

class _LinkDialog extends StatefulWidget {
  const _LinkDialog();

  @override
  State<_LinkDialog> createState() => _LinkDialogState();
}

class _LinkDialogState extends State<_LinkDialog> {
  final _link = TextEditingController();
  bool _wrong = false;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  void _done() {
    final link = webAddress(_link.text);
    if (link == null) return setState(() => _wrong = true);
    Navigator.pop(context, link);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('লিংক যোগ করুন'),
        content: TextField(
          controller: _link,
          autofocus: true,
          autocorrect: false,
          keyboardType: TextInputType.url,
          onSubmitted: (_) => _done(),
          decoration: InputDecoration(hintText: 'https://', errorText: _wrong ? 'ঠিকানাটি সঠিক নয়' : null),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('থাক')),
          TextButton(onPressed: _done, child: const Text('যোগ করুন')),
        ],
      );
}

class _PostRulesCard extends StatelessWidget {
  const _PostRulesCard({
    required this.canPost,
    required this.busy,
    required this.onPost,
  });

  final bool canPost;
  final bool busy;
  final VoidCallback onPost;

  @override
  Widget build(BuildContext context) {
    final buttonEnabled = canPost && !busy;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: RbcColors.sheet,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: C.line,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: RbcColors.accent.withOpacity(.22),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  Icons.verified_user_rounded,
                  color: RbcColors.primary,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'আমি প্রতিজ্ঞা করছিঃ',
                  style: TextStyle(
                    color: RbcColors.primary,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          const _RuleItem(
            text:
                'অশ্লীল, কুরুচিপূর্ণ, অশালীন বা অপমানজনক কোনো লেখা/ছবি পোস্ট করছি না।',
          ),
          const _RuleItem(
            text:
                'কোনো ব্যক্তি, পরিবার, ধর্ম, জাতি, সংগঠন বা সম্প্রদায়কে টার্গেট করে পোস্ট করছি না।',
          ),
          const _RuleItem(
            text:
                'মিথ্যা, গুজব, রাজনৈতিক উসকানি, হুমকি বা বিভ্রান্তিকর তথ্য পোস্ট করছি না।',
          ),
          const _RuleItem(
            text:
                'ব্যক্তিগত তথ্য, ফোন নম্বর, ছবি বা অনুমতি ছাড়া কারো তথ্য প্রকাশ করছি না।',
          ),
          const _RuleItem(
            text:
                'শুধু গ্রাম, ক্লাব, সামাজিক উন্নয়ন, প্রয়োজনীয় তথ্য ও ইতিবাচক বিষয় পোস্ট করছি।',
          ),

          const SizedBox(height: 10),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: lit(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xffF59E0B).withOpacity(.25),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: lit(0xFFB45309),
                  size: 21,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'আমি যদি নিয়ম ভঙ্গ করে কোনো পোস্ট করি, তবে সম্পূর্ণ দায়ভার আমার নিজের।',
                    style: TextStyle(
                      color: lit(0xFF7C2D12).withOpacity(.90),
                      fontWeight: FontWeight.w800,
                      height: 1.38,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: buttonEnabled
                    ? RbcColors.button
                    : RbcColors.button.withOpacity(.30),
                disabledBackgroundColor: RbcColors.button.withOpacity(.30),
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white.withOpacity(.72),
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: buttonEnabled ? onPost : null,
              child: busy
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.3,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 12),
                        Text(
                          'পোস্ট হচ্ছে...',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15.5,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(.16),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withOpacity(.18),
                            ),
                          ),
                          child: const Icon(
                            Icons.send_rounded,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 11),
                        const Flexible(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'প্রতিজ্ঞা মেনে পোস্ট করুন',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15.5,
                                  height: 1.1,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'আমি উপরের নিয়ম মেনেই পোস্ট করছি',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11.5,
                                  height: 1.1,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ),

          if (!canPost) ...[
            const SizedBox(height: 8),
            Center(
              child: Text(
                'পোস্ট করতে কিছু লিখুন অথবা একটি ছবি যোগ করুন',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: RbcColors.primary.withOpacity(.55),
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RuleItem extends StatelessWidget {
  const _RuleItem({
    required this.text,
  });

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 7,
            height: 7,
            margin: const EdgeInsets.only(top: 7),
            decoration: const BoxDecoration(
              color: RbcColors.accent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: RbcColors.primary.withOpacity(.76),
                fontWeight: FontWeight.w700,
                height: 1.38,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ComposerAction extends StatelessWidget {
  const _ComposerAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.on = false,
  });

  final IconData icon;
  final String label;
  final bool on;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = on ? C.brand : RbcColors.primary.withValues(alpha: .82);
    return Semantics(
      button: true,
      selected: on,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Opacity(
          opacity: onTap == null ? .45 : 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, color: color, size: 23),
              const SizedBox(height: 4),
              FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600))),
            ]),
          ),
        ),
      ),
    );
  }
}
