import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/config/site_links.dart';
import 'package:rbc_flutter_professional/core/services/device_files.dart';
import 'package:rbc_flutter_professional/core/services/panjika_notify.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/auth/sign_in_screen.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:rbc_flutter_professional/features/site/site_bridge.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:rbc_flutter_professional/core/services/web_guard.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

/// ওয়েবসাইটের পাতা পুরো পর্দায়: মোবাইল ওয়েবে যেমন দেখায় হুবহু তেমন, লগইনও অ্যাপেরটিই।
class SitePage extends StatefulWidget {
  const SitePage({super.key, required this.path});

  /// '/fund' বা নিজের সাইটের পুরো ঠিকানা।
  final String path;


  @override
  State<SitePage> createState() => _SitePageState();
}

class _SitePageState extends State<SitePage> implements SiteBridgeHost {
  late WebViewController _web;
  VoidCallback? _unwatch;
  bool _dead = false;
  late final SiteBridge _bridge = SiteBridge(this);
  late final AuthController _auth = context.read<AuthController>();
  static Future<String>? _script;

  int _progress = 0;
  bool _failed = false;
  bool _loginOpen = false;
  Color _bar = RbcColors.deep;
  Widget? _fullScreen;
  VoidCallback? _exitFullScreen;

  @override
  void initState() {
    super.initState();
    _script ??= rootBundle.loadString('assets/site/bridge.js');
    C.theme.addListener(_retheme);
    _start();
  }

  void _retheme() {
    unawaited(_web.setBackgroundColor(C.surface).catchError((Object _) {}));
    unawaited(_paint());
  }

  /// অ্যাপের লাইট/ডার্কই ওয়েবের পাতায়; পাতার নিজের বোতামে বদলালে অ্যাপও বদলায়
  Future<void> _paint() async {
    if (!await isTrusted()) return;
    await _web.runJavaScript(webThemeJs(C.dark)).catchError((Object _) {});
  }

  void _start() {
    _unwatch?.call();
    _dead = _failed = false;
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(C.surface)
      ..addJavaScriptChannel('RbcTheme', onMessageReceived: (m) async {
        final night = m.message == 'rbcdark';
        if (night != C.dark && await isTrusted()) C.pick(night);
      })
      ..addJavaScriptChannel('RbcApp', onMessageReceived: (m) => _bridge.handle(m.message))
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _navigate,
          onPageStarted: (_) {
            _setState(() => _failed = false);
            _paint();
            _inject();
          },
          onProgress: (value) => _setState(() => _progress = value),
          onPageFinished: (_) {
            _paint();
            _inject();
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame ?? false) _setState(() => _failed = true);
          },
        ),
      );
    final platform = _web.platform;
    if (platform is AndroidWebViewController) _setUpAndroid(platform);
    _unwatch = WebGuard.watch(_web, () => _setState(() => _dead = _failed = true));
    _web.loadRequest(siteUri(widget.path));
  }

  @override
  void dispose() {
    C.theme.removeListener(_retheme);
    _unwatch?.call();
    super.dispose();
  }

  void _setState(VoidCallback change) {
    if (mounted) setState(change);
  }

  void _setUpAndroid(AndroidWebViewController web) {
    web
      ..setAllowFileAccess(false)
      ..setMediaPlaybackRequiresUserGesture(false)
      // ওয়েবের সব ফাইল বাছাই শুধু ছবির জন্য
      ..setOnShowFileSelector((params) async {
        final picker = ImagePicker();
        final files = params.mode == FileSelectorMode.openMultiple
            ? await picker.pickMultiImage()
            : [await picker.pickImage(source: params.isCaptureEnabled ? ImageSource.camera : ImageSource.gallery)];
        return [for (final f in files) if (f != null) Uri.file(f.path).toString()];
      })
      // পঞ্জিকা ও আবহাওয়া নিজের জেলার সময় দেখাতে অবস্থান চায়
      ..setGeolocationPermissionsPromptCallbacks(
        onShowPrompt: (request) async {
          var allow = false;
          if (isOwnSite(request.origin)) {
            var permission = await Geolocator.checkPermission();
            if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
            allow = permission == LocationPermission.always || permission == LocationPermission.whileInUse;
          }
          return GeolocationPermissionsResponse(allow: allow, retain: false);
        },
      )
      ..setCustomWidgetCallbacks(
        onShowCustomWidget: (widget, onHidden) => _setState(() {
          _fullScreen = widget;
          _exitFullScreen = onHidden;
        }),
        onHideCustomWidget: () => _setState(() => _fullScreen = null),
      );
  }

  Future<void> _inject() async {
    final script = await _script!;
    if (mounted && await isTrusted()) await _web.runJavaScript(script);
  }

  /// নিজের সাইট ভেতরে; WhatsApp, ফোন, Google Sheet বা অন্য সাইট যার যার অ্যাপে।
  Future<NavigationDecision> _navigate(NavigationRequest request) async {
    if (!request.isMainFrame) return NavigationDecision.navigate;
    if (isOwnSite(request.url)) {
      if (nativeScreen(request.url) == null) return NavigationDecision.navigate;
      if (mounted) unawaited(openLink(context, request.url));
      return NavigationDecision.prevent;
    }
    final uri = Uri.tryParse(request.url);
    if (uri != null && const {'https', 'http', 'tel', 'mailto', 'sms', 'whatsapp', 'geo'}.contains(uri.scheme)) {
      try {
        if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) notice('লিংকটি খোলা যায়নি');
      } on PlatformException {
        notice('লিংকটি খোলা যায়নি');
      }
    }
    return NavigationDecision.prevent;
  }

  Future<void> _back() async {
    if (_fullScreen != null) {
      _exitFullScreen?.call();
      return;
    }
    if (!_dead && await _web.canGoBack()) {
      await _web.goBack();
    } else if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final light = ThemeData.estimateBrightnessForColor(_bar) == Brightness.light;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: _fullScreen == null ? _bar : Colors.black,
          body: SafeArea(
            child: _fullScreen ??
                Stack(
                  children: [
                    if (!_dead) WebViewWidget(controller: _web),
                    if (_failed) _Offline(onRetry: () => _dead ? setState(_start) : _web.loadRequest(siteUri(widget.path)), onClose: () => Navigator.pop(context)),
                    if (_progress < 100 && !_failed)
                      LinearProgressIndicator(
                        value: _progress / 100,
                        minHeight: 3,
                        color: RbcColors.accent,
                        backgroundColor: Colors.transparent,
                      ),
                  ],
                ),
          ),
        ),
      ),
    );
  }

  // ---- পাতার অনুরোধ ----

  @override
  Future<bool> isTrusted() async => mounted && isOwnSite(await _web.currentUrl());

  @override
  Future<void> runJavaScript(String code) => _web.runJavaScript(code);

  @override
  String? get uid => _auth.uid;

  @override
  Future<String> webToken() => _auth.webToken();

  @override
  Future<bool> login() async {
    if (_auth.isAuthenticated) return true;
    if (_loginOpen || !mounted) return false;
    _loginOpen = true;
    try {
      return await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const SignInScreen(asPage: true)),
          ) ??
          false;
    } finally {
      _loginOpen = false;
    }
  }

  @override
  Future<void> logout() => _auth.logout();

  @override
  Future<bool> enablePanjikaNotify() => PanjikaNotify.instance.turnOn();

  @override
  Future<Directory> tempDir() => getTemporaryDirectory();

  @override
  Future<void> saveFile(File file, String name, String mime) async {
    final uri = await DeviceFiles.saveToDownloads(file, name, mime);
    if (!mounted) return;
    if (uri == null) return shareFile(file, mime, '');
    await file.delete();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 8),
          content: Text('Downloads/RBC ফোল্ডারে রাখা হয়েছে: $name', maxLines: 2, overflow: TextOverflow.ellipsis),
          action: SnackBarAction(
            label: 'খুলুন',
            textColor: RbcColors.accent,
            onPressed: () async {
              if (!await DeviceFiles.open(uri, mime)) notice('এই ফাইল খোলার কোনো অ্যাপ ফোনে নেই');
            },
          ),
        ),
      );
  }

  @override
  Future<void> shareFile(File file, String mime, String text) async {
    await Share.shareXFiles([XFile(file.path, mimeType: mime)], text: text.isEmpty ? null : text);
  }

  @override
  Future<void> shareText(String text) async {
    await Share.share(text);
  }

  @override
  void notice(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  void color(String css) {
    final color = parseCssHex(css);
    if (color != null) _setState(() => _bar = color);
  }
}

/// ওয়েবসাইট যেভাবে লাইট/ডার্ক মনে রাখে (ThemeProvider.jsx), ঠিক সেভাবে
String webThemeJs(bool dark) => '''
(function () {
  var t = "${dark ? 'rbcdark' : 'rbc'}", d = document.documentElement;
  try { localStorage.setItem("rbc-theme", t); } catch (e) {}
  if (!d) return;
  window.__rbcTheme = t;
  if (d.getAttribute("data-theme") !== t) {
    d.setAttribute("data-theme", t);
    window.dispatchEvent(new StorageEvent("storage", { key: "rbc-theme", newValue: t }));
  }
  if (window.__rbcThemeWatch) return;
  window.__rbcThemeWatch = new MutationObserver(function () {
    var now = d.getAttribute("data-theme");
    if (!now || now === window.__rbcTheme) return;
    window.__rbcTheme = now;
    window.RbcTheme && RbcTheme.postMessage(now);
  });
  window.__rbcThemeWatch.observe(d, { attributes: true, attributeFilter: ["data-theme"] });
})();''';

/// '#7f1d1d' বা '#fff'; অন্য রকম হলে null।
Color? parseCssHex(String css) {
  var hex = css.trim().replaceFirst('#', '');
  if (hex.length == 3) hex = hex.split('').map((c) => '$c$c').join();
  final value = hex.length == 6 ? int.tryParse(hex, radix: 16) : null;
  return value == null ? null : Color(0xFF000000 | value);
}

class _Offline extends StatelessWidget {
  const _Offline({required this.onRetry, required this.onClose});

  final VoidCallback onRetry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: RbcColors.surface,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.wifi_off_rounded, size: 54, color: RbcColors.primary),
              const SizedBox(height: 14),
              const Text('পাতাটি খোলা যায়নি। ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।', textAlign: TextAlign.center),
              const SizedBox(height: 18),
              FilledButton(onPressed: onRetry, child: const Text('আবার চেষ্টা করুন')),
              TextButton(onPressed: onClose, child: const Text('ফিরে যান')),
            ],
          ),
        ),
      ),
    );
  }
}
