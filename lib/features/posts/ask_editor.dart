import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/posts/post_poll.dart' show askMuted;
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:rbc_flutter_professional/ui/format.dart';

class QuestionDraft {
  final text = TextEditingController(), note = TextEditingController();
  final options = [TextEditingController(), TextEditingController()];
  int? correct;

  void dispose() {
    for (final c in [text, note, ...options]) {
      c.dispose();
    }
  }

  List<String> get filled => [for (final o in options) if (o.text.trim().isNotEmpty) o.text.trim()];

  /// খালি ঘর বাদ দিলে সঠিক উত্তরের নতুন জায়গা
  int get correctFilled => options.take(correct!).where((o) => o.text.trim().isNotEmpty).length;

  String? problem(String where) {
    final list = filled;
    if (text.text.trim().isEmpty) return '$where প্রশ্ন লিখুন';
    if (list.length < 2) return '$where অন্তত ২টি বিকল্প লিখুন';
    if ({for (final o in list) o.toLowerCase().replaceAll(RegExp(r'\s+'), ' ')}.length != list.length) return '$where একই বিকল্প দুবার আছে';
    return null;
  }
}

/// পোস্টের সাথে দেওয়ার জন্য লেখা হচ্ছে এমন পোল বা কুইজ
class AskDraft {
  AskDraft({required this.quiz});

  static const maxPollOptions = 10, maxQuizOptions = 6, maxQuestions = 20;

  final bool quiz;
  final title = TextEditingController();
  final questions = [QuestionDraft()];
  bool multiple = false;

  /// কত দিন খোলা থাকবে; ০ মানে সময়সীমা নেই
  int days = 7;

  void dispose() {
    title.dispose();
    for (final q in questions) {
      q.dispose();
    }
  }

  bool get touched => title.text.trim().isNotEmpty || questions.length > 1 || questions.any((q) => q.text.text.trim().isNotEmpty || q.filled.isNotEmpty);

  /// পোস্ট করার আগে কী বাকি; সব ঠিক থাকলে null
  String? get problem {
    if (!quiz) return questions.first.problem('পোলে');
    if (title.text.trim().isEmpty) return 'কুইজের একটি নাম দিন';
    for (final (i, q) in questions.indexed) {
      final where = '${bn(i + 1)} নম্বর প্রশ্নে', p = i == 0 && questions.length == 1 ? q.problem('কুইজে') : q.problem(where);
      if (p != null) return p;
      if (q.correct == null || q.options[q.correct!].text.trim().isEmpty) return '$where সঠিক উত্তরটি বেছে দিন';
    }
    return null;
  }

  Map<String, dynamic> get payload => quiz
      ? {
          'quiz': {
            'title': title.text.trim(),
            'days': days,
            'questions': [
              for (final q in questions) {'text': q.text.text.trim(), 'options': q.filled, 'correct': q.correctFilled, 'note': q.note.text.trim()},
            ],
          },
        }
      : {
          'poll': {'question': questions.first.text.text.trim(), 'options': questions.first.filled, 'multiple': multiple, 'days': days},
        };
}

class AskEditor extends StatefulWidget {
  const AskEditor({super.key, required this.draft, required this.onRemove, this.enabled = true});

  final AskDraft draft;
  final VoidCallback onRemove;
  final bool enabled;

  @override
  State<AskEditor> createState() => _AskEditorState();
}

class _AskEditorState extends State<AskEditor> {
  AskDraft get d => widget.draft;

  /// সরানো ঘরগুলো এই আঁকার পরে ফেলা হয়, চলতি ঘর তখনও সেগুলো ধরে থাকে
  void _later(VoidCallback f) => WidgetsBinding.instance.addPostFrameCallback((_) => f());

  @override
  Widget build(BuildContext context) => IgnorePointer(
        ignoring: !widget.enabled,
        child: Container(
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
          decoration: BoxDecoration(border: Border.all(color: C.line), borderRadius: BorderRadius.circular(12)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(d.quiz ? 'কুইজ' : 'পোল', style: TextStyle(color: RbcColors.primary, fontSize: 16, fontWeight: FontWeight.w700))),
              IconButton(tooltip: d.quiz ? 'কুইজ বাদ দিন' : 'পোল বাদ দিন', onPressed: widget.onRemove, icon: Icon(Icons.close_rounded, size: 20, color: askMuted)),
            ]),
            if (d.quiz) ...[
              _field(d.title, 'কুইজের নাম', max: 300),
              for (final (i, q) in d.questions.indexed) _question(i, q),
              if (d.questions.length < AskDraft.maxQuestions) _add('আরেকটি প্রশ্ন', () => d.questions.add(QuestionDraft())),
            ] else ...[
              _field(d.questions.first.text, 'কী জানতে চান?', max: 300),
              const SizedBox(height: 10),
              _options(d.questions.first, AskDraft.maxPollOptions),
              const SizedBox(height: 4),
              Row(children: [
                Expanded(child: Text('একাধিক বিকল্প বেছে নেওয়া যাবে', style: TextStyle(color: RbcColors.primary, fontSize: 14))),
                Switch(value: d.multiple, activeThumbColor: Colors.white, activeTrackColor: C.solid, inactiveThumbColor: askMuted, inactiveTrackColor: Colors.transparent, trackOutlineColor: WidgetStatePropertyAll(d.multiple ? C.solid : C.line), onChanged: (v) => setState(() => d.multiple = v)),
              ]),
            ],
            const SizedBox(height: 10),
            Text('কত দিন খোলা থাকবে', style: TextStyle(color: askMuted, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [for (final n in const [1, 3, 7, 30, 0]) _day(n)]),
          ]),
        ),
      );

  Widget _day(int n) {
    final on = d.days == n;
    return Semantics(
      selected: on,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => d.days = n),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(color: on ? C.brandA(.1) : null, border: Border.all(color: on ? C.brand : C.line), borderRadius: BorderRadius.circular(8)),
          child: Text(n == 0 ? 'সব সময়' : '${bn(n)} দিন', style: TextStyle(color: on ? C.brand : RbcColors.primary, fontSize: 14, fontWeight: on ? FontWeight.w600 : FontWeight.w400)),
        ),
      ),
    );
  }

  Widget _question(int i, QuestionDraft q) => Padding(
        key: ObjectKey(q),
        padding: const EdgeInsets.only(top: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Divider(height: 1, color: C.line),
          Row(children: [
            Expanded(child: Text('প্রশ্ন ${bn(i + 1)}', style: TextStyle(color: RbcColors.primary, fontSize: 14, fontWeight: FontWeight.w600))),
            if (d.questions.length > 1)
              IconButton(
                tooltip: 'প্রশ্নটি বাদ দিন',
                onPressed: () => setState(() {
                  d.questions.remove(q);
                  _later(q.dispose);
                }),
                icon: Icon(Icons.delete_outline_rounded, size: 20, color: askMuted),
              )
            else
              const SizedBox(height: 48),
          ]),
          _field(q.text, 'প্রশ্নটি লিখুন', max: 300),
          const SizedBox(height: 10),
          Text('সঠিক উত্তরটির পাশের গোল ঘরে চাপুন', style: TextStyle(color: askMuted, fontSize: 13)),
          const SizedBox(height: 6),
          _options(q, AskDraft.maxQuizOptions),
          _field(q.note, 'ব্যাখ্যা (না দিলেও চলে)', max: 500),
        ]),
      );

  Widget _options(QuestionDraft q, int max) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (i, o) in q.options.indexed)
          Padding(
            key: ObjectKey(o),
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              if (d.quiz)
                IconButton(
                  tooltip: q.correct == i ? 'এটি সঠিক উত্তর' : 'এটিকে সঠিক উত্তর করুন',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => q.correct = i),
                  icon: Icon(q.correct == i ? Icons.check_circle_rounded : Icons.radio_button_off_rounded, color: q.correct == i ? C.success : askMuted),
                ),
              Expanded(child: _field(o, 'বিকল্প ${bn(i + 1)}', max: 150, lines: 2)),
              if (q.options.length > 2)
                IconButton(
                  tooltip: 'বিকল্পটি বাদ দিন',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() {
                    q.options.remove(o);
                    final c = q.correct;
                    if (c != null) q.correct = c == i ? null : (c > i ? c - 1 : c);
                    _later(o.dispose);
                  }),
                  icon: Icon(Icons.close_rounded, size: 20, color: askMuted),
                ),
            ]),
          ),
        if (q.options.length < max) _add('আরেকটি বিকল্প', () => q.options.add(TextEditingController())),
      ]);

  Widget _add(String label, VoidCallback f) => TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: C.brand, padding: const EdgeInsets.symmetric(horizontal: 8)),
        onPressed: () => setState(f),
        icon: const Icon(Icons.add_rounded, size: 20),
        label: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
      );

  Widget _field(TextEditingController c, String hint, {required int max, int lines = 4}) {
    OutlineInputBorder edge(Color color) => OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: color));
    return TextField(
      controller: c,
      minLines: 1,
      maxLines: lines,
      maxLength: max,
      textInputAction: TextInputAction.next,
      style: TextStyle(color: RbcColors.primary, fontSize: 15, height: 1.35),
      decoration: InputDecoration(
        hintText: hint,
        counterText: '',
        isDense: true,
        filled: false,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: edge(C.line),
        enabledBorder: edge(C.line),
        focusedBorder: edge(C.brand),
      ),
    );
  }
}
