import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/fund/shell.dart';
import 'package:rbc_flutter_professional/features/news/rich_html.dart';
import 'package:rbc_flutter_professional/features/posts/post_api.dart';
import 'package:rbc_flutter_professional/core/services/web_guard.dart';
import 'package:webview_flutter/webview_flutter.dart';

/*
 * সাজানো লেখার ঘর (পোস্ট, নোটিশ, উৎসব, ই-মেইল)।
 * লেখার অংশটি অ্যাপের ভেতরের নিজস্ব পাতা (assets/editor), ইন্টারনেটের কোনো পাতা নয়; বোতামগুলো নেটিভ।
 * আগের লেখার টেবিল, ছবি, রং সব যেমন আছে তেমনই থাকে।
 * "HTML কোড" চাপলে একই লেখার কোড দেখা ও সরাসরি কোড বসানো যায়।
 */

bool emptyHtml(String html) => !RegExp(r'<(img|table|iframe)', caseSensitive: false).hasMatch(html) && html.replaceAll(RegExp(r'<[^>]*>'), '').replaceAll('&nbsp;', '').trim().isEmpty;

/// গ্যালারি থেকে ছবি বেছে সার্ভারে তুলে তার ঠিকানা; বাতিল করলে null
Future<String?> pickAndUpload({double max = 1920}) async {
  final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: max, maxHeight: max);
  return file == null ? null : PostApi(ApiClient.instance).uploadImage(file.path);
}

/// ফর্মের ঘর: চাপ দিলে পুরো পর্দার লেখার পাতা খোলে, ফিরে এলে লেখাটি এখানে দেখা যায়
class HtmlInput extends StatefulWidget {
  const HtmlInput({super.key, required this.value, required this.onChanged, this.hint = 'এখানে লিখুন', this.title = 'লেখা'});

  final String value, hint, title;
  final ValueChanged<String> onChanged;

  @override
  State<HtmlInput> createState() => _HtmlInputState();
}

class _HtmlInputState extends State<HtmlInput> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final empty = emptyHtml(widget.value);
    return vs([
      Tap(
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
          setState(() => _open = true);
        },
        label: '${widget.title} লিখুন',
        child: box(
          vs([
            if (empty)
              T(widget.hint, s: 15, c: C.muted)
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: ClipRect(child: SingleChildScrollView(physics: const NeverScrollableScrollPhysics(), child: IgnorePointer(child: RichHtml(widget.value, s: 15)))),
              ),
            hs([Ic('edit', size: 15, c: C.brand), T(empty ? 'লিখতে চাপ দিন' : 'বদলাতে চাপ দিন', s: 13, w: 600, c: C.brand)], gap: 6),
          ], gap: 14),
          bd: C.line,
          bg: C.surface,
          r: 12,
          p: pa(14),
        ),
      ),
      if (_open)
        HtmlEditor(
          value: widget.value,
          hint: widget.hint,
          title: widget.title,
          onDone: (v) {
            setState(() => _open = false);
            if (v != widget.value) widget.onChanged(v);
          },
        ),
    ]);
  }
}

/// পুরো পর্দার লেখার পাতা। Back চাপলেও লেখা হারায় না।
class HtmlEditor extends StatefulWidget {
  const HtmlEditor({super.key, required this.value, required this.onDone, this.hint = '', this.title = 'লেখা'});

  final String value, hint, title;
  final ValueChanged<String> onDone;

  @override
  State<HtmlEditor> createState() => _HtmlEditorState();
}

class _HtmlEditorState extends State<HtmlEditor> {
  WebViewController? _web;
  late String _html = widget.value;
  J _state = const {};
  bool _ready = false, _busy = false, _closing = false;
  Timer? _late;
  VoidCallback? _unwatch;
  int _restarts = 0;

  /// HTML কোডের ঘর
  final _code = TextEditingController();
  bool _coding = false;
  String _codeWas = '';

  @override
  void initState() {
    super.initState();
    C.theme.addListener(_recolor);
    _start();
  }

  void _start() {
    if (WebViewPlatform.instance == null) return;
    final web = _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(C.surface)
      ..addJavaScriptChannel('App', onMessageReceived: (m) => _heard(m.message))
      ..setNavigationDelegate(NavigationDelegate(
        // লেখার ভেতরের লিংকে চাপ লাগলেও পাতা ছেড়ে যায় না
        onNavigationRequest: (r) => r.url.startsWith('file:') && r.url.contains('assets/editor/') || !r.isMainFrame ? NavigationDecision.navigate : NavigationDecision.prevent,
        onPageFinished: (_) => _run('open', {'html': _html, 'hint': widget.hint, 'colors': _colors}),
      ))
      ..loadFlutterAsset('assets/editor/index.html');
    // মেমোরির অভাবে লেখার ঘর বন্ধ হলে শেষ লেখাটুকু নিয়ে আবার খোলে; বারবার হলে সাধারণ লেখার ঘর
    _unwatch = WebGuard.watch(web, () {
      if (!mounted) return;
      setState(() {
        _web = null;
        _ready = false;
        if (_restarts++ < 2) _start();
      });
    });
  }

  @override
  void dispose() {
    C.theme.removeListener(_recolor);
    _late?.cancel();
    _unwatch?.call();
    _code.dispose();
    super.dispose();
  }

  Map<String, String> get _colors => {'ink': _css(C.ink), 'bg': _css(C.surface), 'line': _css(C.line), 'muted': _css(C.muted), 'brand': _css(C.brand)};

  void _recolor() {
    unawaited(_web?.setBackgroundColor(C.surface).catchError((Object _) {}));
    for (final MapEntry(:key, :value) in _colors.entries) {
      unawaited(_web?.runJavaScript("document.documentElement.style.setProperty('--$key','$value')").catchError((Object _) {}));
    }
  }

  static String _css(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  void _run(String name, [Object? a, Object? b]) => unawaited(_web?.runJavaScript('Editor.$name(${[a, b].nonNulls.map(jsonEncode).join(',')})').catchError((Object _) {}));

  void _heard(String text) {
    if (!mounted) return;
    final m = mapOf(jsonDecode(text));
    if (m['html'] is String) _html = str(m['html']);
    if (m['type'] == 'done') return _close();
    setState(() {
      if (m['type'] == 'ready') _ready = true;
      if (m['type'] == 'code') {
        _code.text = str(m['code']);
        // লেখার ভেতরে কোডটিই পড়ে থাকলে ফিরে যাওয়ার সময় তা সাজানো লেখা হয়ে যায়
        _codeWas = m['literal'] == true ? '' : _code.text;
        _coding = true;
      }
      if (m['state'] is Map) _state = mapOf(m['state']);
    });
  }

  void _close() {
    if (_closing) return;
    _closing = true;
    widget.onDone(_html);
  }

  void _finish() {
    if (_web == null || !_ready) return _close();
    _fillCode();
    _run('ask');
    // উত্তর না এলে শেষ জানা লেখাটি রাখা হয়
    _late ??= Timer(Duration(seconds: _coding ? 3 : 1), _close);
  }

  void _fillCode() {
    if (!_coding || _code.text == _codeWas) return;
    _codeWas = _code.text;
    _run('fill', _code.text);
  }

  void _toggleCode() {
    if (!_ready) return;
    if (!_coding) return _run('code');
    FocusManager.instance.primaryFocus?.unfocus();
    _fillCode();
    setState(() => _coding = false);
  }

  Future<void> _pasteCode() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
    if (!mounted) return;
    if (text.trim().isEmpty) return notifyError('কপি করা কোনো লেখা নেই');
    final old = _code.selection.isValid ? _code.selection : TextSelection.collapsed(offset: _code.text.length);
    _code.value = TextEditingValue(text: old.textBefore(_code.text) + text + old.textAfter(_code.text), selection: TextSelection.collapsed(offset: old.start + text.length));
    _html = _code.text;
  }

  Future<void> _link() async {
    final text = await promptText(title: 'লিংক দিন', hint: 'https://…');
    if (text == null) return;
    final url = RegExp(r'^(https?:|mailto:|tel:)', caseSensitive: false).hasMatch(text) ? text : 'https://$text';
    _run('link', url);
  }

  Future<void> _image() async {
    try {
      setState(() => _busy = true);
      final url = await pickAndUpload();
      if (url != null) _run('insert', '<p><img src="${const HtmlEscape().convert(url)}" alt="" style="max-width:100%"></p><p><br></p>');
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _table() => _run('insert', '<table style="width:100%"><tbody>${'<tr><td><br></td><td><br></td></tr>' * 3}</tbody></table><p><br></p>');

  Widget _b(Widget child, String label, VoidCallback onTap, {bool on = false}) => Tap(
        onTap: onTap,
        label: label,
        child: box(Center(child: child), w: 42, h: 42, r: 10, bg: on ? C.brandA(.14) : null),
      );

  Widget _cmd(Object look, String label, String cmd, [Object? arg]) {
    final on = arg == null ? _state[cmd] == true : '${_state['block']}' == '$arg';
    final c = on ? C.brand : C.ink;
    return _b(look is IconData ? Icon(look, size: 21, color: c) : T('$look', s: 15, w: 700, c: c), label, () => _run('run', cmd, on && arg != null ? 'p' : arg), on: on);
  }

  Widget _gap() => SizedBox(height: 24, child: VerticalDivider(width: 9, color: C.line));

  Widget _tools() => hScroll([
        _cmd(Icons.undo_rounded, 'আগের অবস্থা', 'undo'),
        _cmd(Icons.redo_rounded, 'আবার করুন', 'redo'),
        _gap(),
        _cmd(Icons.format_bold_rounded, 'মোটা', 'bold'),
        _cmd(Icons.format_italic_rounded, 'বাঁকা', 'italic'),
        _cmd(Icons.format_underlined_rounded, 'নিচে দাগ', 'underline'),
        _cmd(Icons.format_strikethrough_rounded, 'কাটা দাগ', 'strikeThrough'),
        _gap(),
        _cmd('বড়', 'বড় শিরোনাম', 'formatBlock', 'h2'),
        _cmd('ছোট', 'ছোট শিরোনাম', 'formatBlock', 'h3'),
        _cmd(Icons.format_quote_rounded, 'উদ্ধৃতি', 'formatBlock', 'blockquote'),
        _gap(),
        _cmd(Icons.format_list_bulleted_rounded, 'তালিকা', 'insertUnorderedList'),
        _cmd(Icons.format_list_numbered_rounded, 'নম্বর তালিকা', 'insertOrderedList'),
        _cmd(Icons.format_align_left_rounded, 'বামে', 'justifyLeft'),
        _cmd(Icons.format_align_center_rounded, 'মাঝে', 'justifyCenter'),
        _cmd(Icons.format_align_right_rounded, 'ডানে', 'justifyRight'),
        _gap(),
        for (final (name, color) in const [('লাল', 0xFFB91C1C), ('নীল', 0xFF3B2FC9), ('সবুজ', 0xFF15803D), ('কমলা', 0xFFC2410C)])
          _b(box(const SizedBox.shrink(), w: 20, h: 20, r: 20, bg: Color(color)), '$name লেখা', () => _run('run', 'foreColor', _css(Color(color)))),
        _gap(),
        _b(Ic('link', size: 19), 'লিংক', _link),
        _b(_busy ? const Spin() : Ic('image', size: 19), 'ছবি', () => _busy ? null : _image()),
        _b(Icon(Icons.table_chart_outlined, size: 20, color: C.ink), 'টেবিল', _table),
        _cmd(Icons.horizontal_rule_rounded, 'আড়াআড়ি দাগ', 'insertHorizontalRule'),
        _cmd(Icons.format_clear_rounded, 'সাজানো মুছুন', 'removeFormat'),
      ], gap: 2, p: pd(6, 3));

  Widget _tableTools() => hScroll([
        for (final (t, k) in const [('+ সারি', 'row'), ('+ কলাম', 'col'), ('সারি মুছুন', 'cut')])
          Tap(onTap: () => _run('grow', k), child: box(T(t, s: 13, w: 600, c: k == 'cut' ? C.danger : C.brand), bg: C.brandA(.08), r: 8, p: pd(12, 7))),
      ], p: pd(10, 6));

  Widget _codeTools() => hs([
        ex(T('কোড বসিয়ে “লেখা দেখুন” চাপুন', s: 13, c: C.muted)),
        Tap(onTap: _pasteCode, label: 'কপি করা কোড বসান', child: box(T('পেস্ট করুন', s: 13, w: 600, c: C.brand), bg: C.brandA(.08), r: 8, p: pd(12, 7))),
      ], gap: 8);

  Widget _codeField() => TextField(
        controller: _code,
        expands: true,
        maxLines: null,
        minLines: null,
        keyboardType: TextInputType.multiline,
        textAlignVertical: TextAlignVertical.top,
        autocorrect: false,
        enableSuggestions: false,
        style: TextStyle(fontFamily: 'monospace', fontFamilyFallback: const ['Kalpurush'], fontSize: 14, height: 1.55, color: C.ink),
        cursorColor: C.brand,
        onChanged: (v) => _html = v,
        decoration: InputDecoration(
          border: InputBorder.none,
          contentPadding: pa(16),
          hintText: 'এখানে HTML কোড পেস্ট করুন',
          hintStyle: TextStyle(fontFamily: 'Kalpurush', fontSize: 15, color: C.muted),
        ),
      );

  @override
  Widget build(BuildContext context) => Layer(
        onBack: _finish,
        child: ColoredBox(
          color: C.surface,
          child: Padding(
            padding: po(b: MediaQuery.viewInsetsOf(context).bottom),
            child: Column(children: [
              TopBar(title: widget.title, onBack: _finish, menu: false, right: [Btn('হয়ে গেছে', onTap: _finish, p: pd(16, 9), s: 14, bg: RbcColors.accent, c: RbcColors.onAccent)]),
              if (_web != null) Container(width: double.infinity, decoration: BoxDecoration(color: C.surface2, border: bottomLine()), child: vs([
                  hs([
                    ex(_coding ? Padding(padding: pd(14, 6), child: _codeTools()) : _tools()),
                    _gap(),
                    Tap(
                      onTap: _toggleCode,
                      label: _coding ? 'সাজানো লেখায় ফিরুন' : 'সরাসরি HTML কোড দিন',
                      child: Padding(padding: pd(6, 6), child: box(T(_coding ? 'লেখা দেখুন' : 'HTML কোড', s: 13, w: 700, c: C.brand), bg: C.brandA(_coding ? .16 : .08), r: 8, p: pd(10, 8))),
                    ),
                  ]),
                  if (!_coding && _state['table'] == true) _tableTools(),
                ])),
              ex(_web == null
                  ? SingleChildScrollView(padding: pa(16), child: Input(value: _html, lines: 12, hint: widget.hint, onChanged: (v) => _html = v))
                  : Stack(fit: StackFit.expand, children: [Offstage(offstage: _coding, child: WebViewWidget(controller: _web!)), if (_coding) _codeField(), if (!_ready) Center(child: const Spin())])),
            ]),
          ),
        ),
      );
}
