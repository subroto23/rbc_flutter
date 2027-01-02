import 'package:html/dom.dart';
import 'package:html/parser.dart' show parseFragment;

/*
 * ওয়েবের যে সাজ অ্যাপের HTML ঘর আঁকতে পারে না, তা কাছাকাছি কিছুতে বদলায় (শুধু দেখানোর সময়, সংরক্ষিত লেখা একই থাকে):
 * পাশাপাশি ঘর (flex, grid) → টেবিল, রঙের ঢেউ (gradient) → তার প্রথম রং।
 */

final _needs = RegExp(r'display\s*:\s*(inline-)?(flex|grid)|gradient\(', caseSensitive: false);
final _gradient = RegExp(r'^background(-image)?$');
final _color = RegExp(r'(?:rgba?|hsla?)\([^)]*\)|#[0-9a-f]{3,8}\b|(?<=[(,]\s*)(?!to\b|from\b|at\b|circle\b|ellipse\b)[a-z]+(?=\s*[,)\s])', caseSensitive: false);

/// একই লেখা বারবার আঁকার সময় আবার হিসাব হয় না
final _done = <String, String>{};

String fitHtml(String html) {
  if (!_needs.hasMatch(html)) return html;
  final known = _done[html];
  if (known != null) return known;
  final root = parseFragment(html);
  // ভেতরেরটি আগে, যাতে বাইরের ঘর সরালেও তার কাজ শেষ থাকে
  for (final e in root.querySelectorAll('[style]').reversed) {
    _fit(e);
  }
  if (_done.length > 20) _done.clear();
  return _done[html] = root.outerHtml;
}

Map<String, String> _read(Element e) => {
      for (final d in (e.attributes['style'] ?? '').split(';'))
        if (d.indexOf(':') case final i when i > 0) d.substring(0, i).trim().toLowerCase(): d.substring(i + 1).trim(),
    };

void _write(Element e, Map<String, String> css) => e.attributes['style'] = css.entries.map((d) => '${d.key}:${d.value}').join(';');

void _fit(Element e) {
  final css = _read(e);
  for (final k in css.keys.where(_gradient.hasMatch).toList()) {
    if (!css[k]!.contains('gradient(')) continue;
    final first = _color.firstMatch(css.remove(k)!)?.group(0);
    if (first != null) css['background-color'] = first;
  }
  final display = css['display'] ?? '';
  if (display.contains('flex') || display.contains('grid')) {
    css['display'] = display.startsWith('inline') ? 'inline-block' : 'block';
    final columns = _columns(e, css, display.contains('grid'));
    if (columns > 1) _table(e, css, columns);
    css.removeWhere((k, _) => k.startsWith('flex') || k.startsWith('grid') || k.startsWith('justify') || k.startsWith('align') || k.endsWith('gap'));
  }
  _write(e, css);
}

/// ফোনের পর্দায় পাশাপাশি কয়টি ঘর; ১ মানে নিচে নিচে
int _columns(Element e, Map<String, String> css, bool grid) {
  final count = e.children.length;
  // ঘরের বাইরে খোলা লেখা থাকলে টেবিলে ভাঙলে তা হারাত
  if (count < 2 || e.nodes.any((n) => n is Text && n.text.trim().isNotEmpty)) return 1;
  if (grid) {
    final t = css['grid-template-columns'] ?? '', repeat = RegExp(r'^repeat\(\s*(\d+)').firstMatch(t);
    final n = repeat != null ? int.parse(repeat.group(1)!) : (t.isEmpty || t.contains('auto-') ? 1 : t.replaceAll(RegExp(r'\([^)]*\)'), '').trim().split(RegExp(r'\s+')).length);
    return n > 4 ? 1 : n;
  }
  final flow = '${css['flex-direction'] ?? ''} ${css['flex-flow'] ?? ''}';
  return flow.contains('column') || count > 4 ? 1 : count;
}

void _table(Element e, Map<String, String> css, int columns) {
  final cells = e.children.toList();
  final even = css.containsKey('grid-template-columns') || cells.any((c) => RegExp(r'(^|;)\s*flex(-grow)?\s*:\s*[1-9]').hasMatch(c.attributes['style'] ?? ''));
  final wide = even || (css['justify-content'] ?? '').startsWith('space');
  final table = Element.tag('table')..attributes['style'] = 'border:0${wide ? ';width:100%' : ''}', body = Element.tag('tbody');
  final top = switch (css['align-items']) { 'center' => 'middle', 'flex-end' || 'end' => 'bottom', _ => 'top' };
  for (var i = 0; i < cells.length; i += columns) {
    final row = Element.tag('tr');
    for (var k = i; k < i + columns; k++) {
      final cell = Element.tag('td')..attributes['style'] = 'border:0;padding:3px;vertical-align:$top${even ? ';width:${100 ~/ columns}%' : ''}';
      if (k < cells.length) cell.append(cells[k]..remove());
      row.append(cell);
    }
    body.append(row);
  }
  e.nodes.clear();
  e.append(table..append(body));
}
