import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/posts/post_api.dart';
import 'package:rbc_flutter_professional/features/posts/quiz_screen.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:rbc_flutter_professional/ui/format.dart';

Color get askMuted => RbcColors.primary.withValues(alpha: .62);

/// "২ দিন বাকি"; সময়সীমা না থাকলে খালি
String timeLeft(Map<dynamic, dynamic> ask) {
  if (ask['closed'] == true) return 'সময় শেষ';
  final end = DateTime.tryParse('${ask['endsAt'] ?? ''}');
  if (end == null) return '';
  final left = end.difference(uiNow());
  if (left.isNegative) return 'সময় শেষ';
  if (left.inHours >= 24) return '${bnDigits((left.inHours / 24).round())} দিন বাকি';
  if (left.inMinutes >= 60) return '${bnDigits(left.inHours)} ঘণ্টা বাকি';
  return '${bnDigits(left.inMinutes + 1)} মিনিট বাকি';
}

bool isOver(Map<dynamic, dynamic> ask) => timeLeft(ask) == 'সময় শেষ';

/// উত্তর পাঠিয়ে একই পোস্টের পোল/কুইজে নতুন ফল বসায়, তাই তালিকা স্ক্রল করে ফিরলেও ফল থাকে।
/// ব্যর্থ হলে কারণটি ফেরত দেয়, সফল হলে null।
Future<String?> sendAnswer(BuildContext context, Map<String, dynamic> post, List<int> picks) async {
  final user = context.read<AuthController>().user;
  if (user == null) return 'অংশ নিতে আগে লগইন করুন';
  final api = PostApi(ApiClient.instance), id = '${post['_id']}', key = post['quiz'] is Map ? 'quiz' : 'poll';
  void put(Map<String, dynamic> from) {
    final fresh = from[key];
    if (fresh is Map) {
      (post[key] as Map)
        ..clear()
        ..addAll(fresh);
    }
  }

  try {
    put(await api.answer(id, picks, user.token));
    return null;
  } on DioException catch (e) {
    final code = e.response?.statusCode ?? 0, data = e.response?.data;
    // সময় শেষ, বা অন্য ফোন থেকে আগেই অংশ নেওয়া: এখনকার ফলটিই দেখানো
    if (code == 409) {
      try {
        put(await api.post(id, user.token));
      } catch (_) {}
    }
    if (code >= 400 && code < 500 && code != 401 && data is Map && data['message'] is String) return data['message'] as String;
    return ApiClient.messageFrom(e);
  } catch (e) {
    return ApiClient.messageFrom(e);
  }
}

/// পোস্টের পোল বা কুইজ; কোনোটি না থাকলে কিছুই আঁকে না
class PostPoll extends StatelessWidget {
  const PostPoll({super.key, required this.post, this.onChanged});

  final Map<String, dynamic> post;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final Widget child;
    if (post['poll'] is Map) {
      child = _Poll(key: ValueKey('poll-${post['_id']}'), post: post, onChanged: onChanged);
    } else if (post['quiz'] is Map) {
      child = _Quiz(key: ValueKey('quiz-${post['_id']}'), post: post, onChanged: onChanged);
    } else {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(border: Border.all(color: C.line), borderRadius: BorderRadius.circular(12)),
      child: child,
    );
  }
}

Widget _title(String text) => Text(text, style: TextStyle(color: RbcColors.primary, fontSize: 16, height: 1.4, fontWeight: FontWeight.w700));

Widget _meta(List<String> parts) => Text(joinParts(parts), style: TextStyle(color: askMuted, fontSize: 13, height: 1.4));

ButtonStyle askButton() => FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(44),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      disabledBackgroundColor: RbcColors.button.withValues(alpha: .3),
      disabledForegroundColor: Colors.white70,
    );

class _Poll extends StatefulWidget {
  const _Poll({super.key, required this.post, this.onChanged});

  final Map<String, dynamic> post;
  final VoidCallback? onChanged;

  @override
  State<_Poll> createState() => _PollState();
}

class _PollState extends State<_Poll> {
  /// পাঠানোর আগে বাছাই করা (একাধিক বাছাইয়ের পোল, বা মত বদলানোর সময়)
  Set<int>? _picked;
  bool _busy = false;

  Map<String, dynamic> get _poll => widget.post['poll'] as Map<String, dynamic>;
  Set<int> get _mine => {for (final i in _poll['mine'] as List? ?? const []) (i as num).toInt()};

  Future<void> _send(Set<int> picks) async {
    if (_busy || picks.isEmpty) return;
    setState(() {
      _busy = true;
      _picked = picks;
    });
    final bar = ScaffoldMessenger.of(context);
    final problem = await sendAnswer(context, widget.post, picks.toList()..sort());
    if (problem != null) bar.showSnackBar(SnackBar(content: Text(problem)));
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (problem == null || isOver(_poll)) _picked = null;
      if (problem != null && _poll['multiple'] != true) _picked = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final poll = _poll, multiple = poll['multiple'] == true, over = isOver(poll), mine = _mine;
    final voted = mine.isNotEmpty, voting = !over && (!voted || _picked != null), picked = _picked ?? const <int>{};
    final options = maps(poll['options']), people = numOf(poll['people']);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _title('${poll['question'] ?? ''}'),
      if (voting && multiple) ...[const SizedBox(height: 2), _meta(const ['একাধিক বেছে নেওয়া যায়'])],
      const SizedBox(height: 12),
      for (final (i, o) in options.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: voting
              ? AskOption(
                  text: '${o['text']}',
                  on: picked.contains(i),
                  square: multiple,
                  onTap: _busy
                      ? null
                      : () => multiple ? setState(() => _picked = picked.contains(i) ? ({...picked}..remove(i)) : {...picked, i}) : _send({i}),
                )
              : ShareBar(text: '${o['text']}', part: pct(numOf(o['votes']), people), mine: mine.contains(i)),
        ),
      if (voting && multiple)
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 10),
          child: FilledButton(style: askButton(), onPressed: picked.isEmpty || _busy ? null : () => _send(picked), child: Text(_busy ? 'পাঠানো হচ্ছে…' : 'ভোট দিন')),
        ),
      const SizedBox(height: 2),
      Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
        _meta([people > 0 ? '${bn(people)} জন ভোট দিয়েছেন' : 'এখনো কেউ ভোট দেননি', timeLeft(poll)]),
        if (voted && !over) ...[
          _meta(const [' ·']),
          InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: _busy ? null : () => setState(() => _picked = voting ? null : mine),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Text(voting ? 'থাক' : 'মত বদলান', style: TextStyle(color: C.brand, fontSize: 13, height: 1.4, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ]),
    ]);
  }
}

/// বেছে নেওয়ার ঘর
class AskOption extends StatelessWidget {
  const AskOption({super.key, required this.text, required this.on, this.square = false, this.onTap});

  final String text;
  final bool on, square;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final icon = square ? (on ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded) : (on ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded);
    return Semantics(
      selected: on,
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 46),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(border: Border.all(color: on ? C.brand : C.line, width: on ? 1.5 : 1), borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              Icon(icon, size: 20, color: on ? C.brand : askMuted),
              const SizedBox(width: 10),
              Expanded(child: Text(text, style: TextStyle(color: RbcColors.primary, fontSize: 15, height: 1.35))),
            ]),
          ),
        ),
      ),
    );
  }
}

/// ফলের ঘর: কত ভাগ মানুষ এটি বেছেছেন। কুইজে [right] দিয়ে সঠিক বা ভুল বোঝায়।
class ShareBar extends StatelessWidget {
  const ShareBar({super.key, required this.text, required this.part, this.mine = false, this.right});

  final String text;
  final double part;
  final bool mine;

  /// true সঠিক উত্তর, false ভুল করে বাছা, null সাধারণ
  final bool? right;

  @override
  Widget build(BuildContext context) {
    final color = switch (right) { true => C.success, false => C.danger, null => C.brand };
    final strong = mine || right == true;
    return Semantics(
      label: '$text, ${bnDigits(part.round())} শতাংশ${mine ? ', আপনার উত্তর' : ''}${right == true ? ', সঠিক' : ''}',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(children: [
          Positioned.fill(child: ColoredBox(color: RbcColors.primary.withValues(alpha: .05))),
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: part / 100),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOut,
              builder: (_, v, __) => FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: v,
                child: ColoredBox(color: strong || right == false ? color.withValues(alpha: .2) : RbcColors.primary.withValues(alpha: .09)),
              ),
            ),
          ),
          Container(
            constraints: const BoxConstraints(minHeight: 46),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(children: [
              if (mine || right != null) ...[Icon(right == false ? Icons.close_rounded : Icons.check_rounded, size: 18, color: color), const SizedBox(width: 8)],
              Expanded(child: Text(text, style: TextStyle(color: RbcColors.primary, fontSize: 15, height: 1.35, fontWeight: strong ? FontWeight.w700 : FontWeight.w400))),
              const SizedBox(width: 10),
              Text('${bnDigits(part.round())}%', style: TextStyle(color: RbcColors.primary, fontSize: 14, fontWeight: FontWeight.w600)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Quiz extends StatefulWidget {
  const _Quiz({super.key, required this.post, this.onChanged});

  final Map<String, dynamic> post;
  final VoidCallback? onChanged;

  @override
  State<_Quiz> createState() => _QuizState();
}

class _QuizState extends State<_Quiz> {
  Future<void> _open() async {
    if (context.read<AuthController>().user == null && (widget.post['quiz'] as Map)['open'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('অংশ নিতে আগে লগইন করুন')));
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => QuizScreen(post: widget.post)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final quiz = widget.post['quiz'] as Map<String, dynamic>, mine = quiz['mine'], count = (quiz['questions'] as List? ?? const []).length;
    final people = numOf(quiz['people']), results = quiz['open'] == true;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _title('${quiz['title'] ?? ''}'),
      const SizedBox(height: 4),
      _meta(['${bn(count)}টি প্রশ্নের কুইজ', if (people > 0) '${bn(people)} জন অংশ নিয়েছেন', timeLeft(quiz)]),
      const SizedBox(height: 12),
      if (mine is Map) ...[
        Text('আপনি ${bn(count)}টির মধ্যে ${bn(mine['score'])}টি সঠিক দিয়েছেন', style: TextStyle(color: RbcColors.primary, fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
      ],
      results
          ? OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                side: BorderSide(color: C.line),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: _open,
              child: const Text('উত্তর ও ফল দেখুন'),
            )
          : FilledButton(style: askButton(), onPressed: isOver(quiz) ? null : _open, child: const Text('কুইজে অংশ নিন')),
    ]);
  }
}
