import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:rbc_flutter_professional/features/fund/fund_data.dart';

/// ওয়েবের globals.css-এর রং; লাইট ও ডার্ক।
class C {
  C._();

  static bool get dark => theme.value;

  /// লাইট/ডার্ক; বদলালে খোলা সব পাতা নতুন রঙে আঁকা হয়।
  static final theme = ValueNotifier<bool>(false);
  static bool _loaded = false;
  static const _store = FlutterSecureStorage();
  static const _key = 'web_ui_theme';

  static bool _picked = false;

  /// অ্যাপ খোলার সময় একবার। বাছাই না করা পর্যন্ত ফোনের সেটিং অনুযায়ী, ওয়েবের মতোই।
  static Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    followPhone();
    try {
      final saved = await _store.read(key: _key);
      if (saved != null && !_picked) {
        _picked = true;
        theme.value = saved == 'dark';
      }
    } catch (_) {}
  }

  /// ফোনের সেটিং বদলালে; নিজে বাছাই করা থাকলে কিছু হয় না
  static void followPhone() {
    if (!_picked) theme.value = WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
  }

  static void toggle() => pick(!theme.value);

  /// পুরো অ্যাপের একটাই বাছাই
  static void pick(bool night) {
    _picked = true;
    theme.value = night;
    _store.write(key: _key, value: night ? 'dark' : 'light').catchError((_) {});
  }

  static Color _c(int light, int night) => Color(0xFF000000 | (dark ? night : light));

  static Color get ink => _c(0x1C1B2E, 0xE9E7F7);
  static Color get muted => _c(0x54526A, 0xA09EBA);
  static Color get surface => _c(0xFFFFFF, 0x1B1A2A);
  static Color get surface2 => _c(0xF5F4FB, 0x14131F);
  static Color get line => _c(0xE4E2F0, 0x34324A);
  static Color get brand => _c(0x3B2FC9, 0x8B82FF);
  static Color get solid => _c(0x3B2FC9, 0x5B50E6);
  static Color get gold => _c(0xF2B134, 0xF5C35A);
  static Color get accent => _c(0xC2410C, 0xF39350);
  static Color get success => _c(0x15803D, 0x3CCF91);
  static Color get danger => _c(0xB91C1C, 0xFF6B62);

  static Color lineA(double a) => line.withValues(alpha: a);
  static Color brandA(double a) => brand.withValues(alpha: a);

  // গ্রাফের রং (.viz)
  static List<Color> get viz => [
        for (final v in dark
            ? const [0x338CED, 0xE76624, 0x00A888, 0xD28E05, 0xE24D8B, 0x0AAC23, 0x9887EF]
            : const [0x257DE0, 0xF47230, 0x00B894, 0xF2A600, 0xEE7FAC, 0x008A17, 0x6A4CE2])
          Color(0xFF000000 | v),
      ];
  static Color get vizOther => _c(0xA3A3B0, 0x6F6F7C);
  static Color get vizIn => _c(0x008A17, 0x0AAC23);
  static Color get vizOut => _c(0xEC4647, 0xEB6263);
}

const _gray = <int, List<int>>{
  50: [0xF9F9FC, 0x181725], 100: [0xF3F3F8, 0x1E1D2D], 200: [0xE7E6F0, 0x28273A], 300: [0xD3D2E1, 0x3E3C54], //
  400: [0xA09EB4, 0x706E8A], 500: [0x74728A, 0x9694AE], 600: [0x55536A, 0xB4B2CA], 700: [0x3E3C52, 0xCDCBDE],
  800: [0x28273A, 0xE0DEEE], 900: [0x191828, 0xECEBF7],
};

/// Tailwind রং: tw('rose', 600), tw('rose', 500, .1)
Color tw(String name, int shade, [double a = 1]) {
  final v = name == 'slate' ? 0xFF000000 | _gray[shade]![C.dark ? 1 : 0] : fundPalette[name]![shade]!;
  return Color(v).withValues(alpha: a);
}

Color dl(Color light, Color night) => C.dark ? night : light;

/// লাইটের একটি রং; ডার্কে একই আভা রেখে হালকা জমিন গাঢ় হয়, গাঢ় লেখা হালকা হয়।
Color lit(int value) {
  final color = Color(value);
  if (!C.dark) return color;
  final h = HSLColor.fromColor(color);
  if (h.lightness > .78) {
    final tint = h.withSaturation(h.saturation.clamp(0, .7)).withLightness(.55).toColor();
    return Color.alphaBlend(tint.withValues(alpha: .06 + (1 - h.lightness) * .8), C.surface);
  }
  return h.lightness > .6 ? color : h.withLightness(.74).withSaturation(h.saturation.clamp(0, .75)).toColor();
}

/// text-X-700 dark:text-X-400
Color tone(String name, [int light = 700, int night = 400]) => dl(tw(name, light), tw(name, night));

/// bg-X-50 dark:bg-X-500/10
Color tint(String name, [int light = 50, double night = .1]) => dl(tw(name, light), tw(name, 500, night));
