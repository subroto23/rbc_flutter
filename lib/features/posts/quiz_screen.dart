import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/posts/post_poll.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:rbc_flutter_professional/ui/format.dart';

/// কুইজ: একটি একটি করে প্রশ্ন, শেষে ফল ও সঠিক উত্তর
class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.post});

  final Map<String, dynamic> post;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final _picks = <int, int>{};
  int _at = 0;
  bool _busy = false;

  Map<String, dynamic> get _quiz => widget.post['quiz'] as Map<String, dynamic>;

  Future<void> _send(int count) async {
    setState(() => _busy = true);
    final bar = ScaffoldMessenger.of(context);
    final problem = await sendAnswer(context, widget.post, [for (var i = 0; i < count; i++) _picks[i]!]);
    if (problem != null) bar.showSnackBar(SnackBar(content: Text(problem)));
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _leave() async {
    final go = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('কুইজ থেকে বের হবেন?'),
        content: const Text('উত্তর এখনো জমা হয়নি। পরে আবার শুরু থেকে অংশ নেওয়া যাবে।'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('না')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('বের হই')),
        ],
      ),
    );
    if (go == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final results = _quiz['open'] == true, questions = maps(_quiz['questions']);
    return PopScope(
      canPop: results || (_picks.isEmpty && !_busy),
      onPopInvokedWithResult: (done, _) {
        if (!done && !_busy) _leave();
      },
      child: Scaffold(
        backgroundColor: RbcColors.sheet,
        appBar: AppBar(title: Text(results ? 'কুইজের ফল' : 'কুইজ')),
        body: SafeArea(child: results ? _results(questions) : _play(questions)),
      ),
    );
  }

  TextStyle _text(double s, [FontWeight w = FontWeight.w400]) => TextStyle(color: RbcColors.primary, fontSize: s, height: 1.4, fontWeight: w);

  Widget _play(List<J> questions) {
    final q = questions[_at], last = _at == questions.length - 1, chosen = _picks[_at];
    return Column(children: [
      LinearProgressIndicator(value: (_at + 1) / questions.length, minHeight: 3, color: C.brand, backgroundColor: C.line),
      Expanded(
        child: ListView(key: ValueKey(_at), padding: const EdgeInsets.fromLTRB(16, 20, 16, 16), children: [
          Text('${_quiz['title']}', style: TextStyle(color: askMuted, fontSize: 14, height: 1.4)),
          const SizedBox(height: 2),
          Text('প্রশ্ন ${bn(_at + 1)}/${bn(questions.length)}', style: TextStyle(color: askMuted, fontSize: 14, height: 1.4)),
          const SizedBox(height: 14),
          Text('${q['text']}', style: _text(20, FontWeight.w700)),
          const SizedBox(height: 18),
          for (final (i, o) in maps(q['options']).indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AskOption(text: '${o['text']}', on: chosen == i, onTap: _busy ? null : () => setState(() => _picks[_at] = i)),
            ),
        ]),
      ),
      Container(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: C.line))),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(children: [
          if (_at > 0) ...[TextButton(onPressed: _busy ? null : () => setState(() => _at--), child: const Text('আগের প্রশ্ন')), const SizedBox(width: 10)],
          Expanded(
            child: FilledButton(
              style: askButton(),
              onPressed: chosen == null || _busy ? null : () => last ? _send(questions.length) : setState(() => _at++),
              child: Text(_busy ? 'জমা হচ্ছে…' : last ? 'উত্তর জমা দিন' : 'পরের প্রশ্ন'),
            ),
          ),
        ]),
      ),
    ]);
  }

  Widget _results(List<J> questions) {
    final mine = _quiz['mine'], people = numOf(_quiz['people']), picks = mine is Map ? mine['picks'] as List : const [];
    return ListView(padding: const EdgeInsets.fromLTRB(16, 20, 16, 28), children: [
      Text('${_quiz['title']}', style: _text(20, FontWeight.w700)),
      const SizedBox(height: 8),
      if (mine is Map) Text('আপনি ${bn(questions.length)}টির মধ্যে ${bn(mine['score'])}টি সঠিক দিয়েছেন।', style: _text(17, FontWeight.w600)),
      Text(
        people > 0 ? joinParts(['${bn(people)} জন অংশ নিয়েছেন', if (_quiz['average'] != null) 'গড়ে ${bn(_quiz['average'], digits: 1)}টি সঠিক', timeLeft(_quiz)]) : joinParts(['এখনো কেউ অংশ নেননি', timeLeft(_quiz)]),
        style: TextStyle(color: askMuted, fontSize: 14, height: 1.5),
      ),
      for (final (n, q) in questions.indexed) ...[
        Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: Divider(height: 1, color: C.line)),
        Text('${bn(n + 1)}. ${q['text']}', style: _text(16, FontWeight.w700)),
        const SizedBox(height: 10),
        for (final (i, o) in maps(q['options']).indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ShareBar(
              text: '${o['text']}',
              part: pct(numOf(o['votes']), people),
              mine: n < picks.length && picks[n] == i,
              right: q['correct'] == i ? true : (n < picks.length && picks[n] == i ? false : null),
            ),
          ),
        if (truthy(q['note'])) Padding(padding: const EdgeInsets.only(top: 2), child: Text('${q['note']}', style: TextStyle(color: askMuted, fontSize: 14, height: 1.5))),
      ],
    ]);
  }
}
