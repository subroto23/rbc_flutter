import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:rbc_flutter_professional/ui/controls.dart';
import 'package:rbc_flutter_professional/ui/layout.dart';

/// খোলা শিট, মেনু ও ভেতরের পাতা: ফোনের Back চাপলে সবার উপরেরটি আগে বন্ধ হয়।
class BackStack {
  BackStack._();

  static final _open = <(Object, VoidCallback)>[];

  static void add(Object owner, VoidCallback close) {
    remove(owner);
    _open.add((owner, close));
  }

  static void remove(Object owner) => _open.removeWhere((x) => x.$1 == owner);
  static bool isTop(Object owner) => _open.isNotEmpty && _open.last.$1 == owner;
}

/// [open] থাকা অবস্থায় Back চাপলে পাতা না ছেড়ে [onBack] চলে।
class BackLayer extends StatefulWidget {
  const BackLayer({super.key, required this.open, required this.onBack, required this.child});

  final bool open;
  final VoidCallback onBack;
  final Widget child;

  @override
  State<BackLayer> createState() => _BackLayerState();
}

class _BackLayerState extends State<BackLayer> {
  void _sync() => widget.open ? BackStack.add(this, () => widget.onBack()) : BackStack.remove(this);

  @override
  void initState() {
    super.initState();
    if (widget.open) _sync();
  }

  @override
  void didUpdateWidget(BackLayer old) {
    super.didUpdateWidget(old);
    if (old.open != widget.open) _sync();
  }

  @override
  void dispose() {
    BackStack.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !widget.open,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && BackStack.isTop(this)) widget.onBack();
        },
        child: widget.child,
      );
}

/// পাতার উপরে ভাসা স্তর (React-এর createPortal-এর মতো): মূল পাতার সাথেই হালনাগাদ হয়।
class Layer extends StatefulWidget {
  const Layer({super.key, required this.child, this.onBack});

  final Widget child;
  final VoidCallback? onBack;

  @override
  State<Layer> createState() => _LayerState();
}

class _LayerState extends State<Layer> {
  final _portal = OverlayPortalController()..show();

  @override
  Widget build(BuildContext context) => BackLayer(
        open: widget.onBack != null,
        onBack: () => widget.onBack?.call(),
        child: OverlayPortal(
          controller: _portal,
          overlayChildBuilder: (_) => Positioned.fill(child: Material(type: MaterialType.transparency, child: widget.child)),
          child: const SizedBox.shrink(),
        ),
      );
}

/// নিচ থেকে উঠে আসা শিট।
class Sheet extends StatelessWidget {
  const Sheet({super.key, this.open = true, required this.onClose, required this.title, required this.child, this.footer, this.head, this.wide = false});

  final bool open, wide;
  final VoidCallback onClose;
  final String title;
  final Widget child;
  final Widget? footer;

  /// শিরোনামের নিচে আটকে থাকা অংশ (যেমন খোঁজার ঘর)
  final Widget? head;

  @override
  Widget build(BuildContext context) {
    if (!open) return const SizedBox.shrink();
    return Layer(onBack: onClose, child: _SheetBody(sheet: this));
  }
}

class _SheetBody extends StatefulWidget {
  const _SheetBody({required this.sheet});

  final Sheet sheet;

  @override
  State<_SheetBody> createState() => _SheetBodyState();
}

class _SheetBodyState extends State<_SheetBody> with SingleTickerProviderStateMixin {
  late final _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 220))..forward();
  double _drag = 0;

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.sheet;
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final curve = CurvedAnimation(parent: _in, curve: Curves.easeOutCubic);
    final big = media.size.width >= 640;
    return Stack(
      children: [
        Positioned.fill(
          child: FadeTransition(opacity: curve, child: GestureDetector(onTap: s.onClose, child: const ColoredBox(color: Color(0x73000000)))),
        ),
        Positioned.fill(
          bottom: keyboard,
          child: Align(
            alignment: big ? Alignment.center : Alignment.bottomCenter,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(curve),
              child: Transform.translate(
                offset: Offset(0, _drag),
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: big ? (s.wide ? 672 : 512) : double.infinity,
                    maxHeight: ((media.size.height - keyboard) * .92).clamp(120, media.size.height - keyboard - media.padding.top),
                  ),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(color: C.surface, borderRadius: big ? BorderRadius.circular(12) : const BorderRadius.vertical(top: Radius.circular(16))),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onVerticalDragUpdate: (d) => setState(() => _drag = (_drag + d.delta.dy).clamp(0, 2000)),
                        onVerticalDragEnd: (d) {
                          final close = _drag > 120 || (d.primaryVelocity ?? 0) > 700;
                          setState(() => _drag = 0);
                          if (close) s.onClose();
                        },
                        child: vs([
                          Center(child: box(null, w: 40, h: 6, r: 6, bg: C.line, mg: po(t: 10))),
                          Padding(
                            padding: po(l: 20, r: 20, t: 12, b: 8),
                            child: hs([ex(T(s.title, s: 18, w: 700, max: 1)), IconBtn(onTap: s.onClose, label: 'বন্ধ করুন', icon: 'close', iconSize: 19)], gap: 12),
                          ),
                        ]),
                      ),
                      if (s.head != null) Padding(padding: po(l: 20, r: 20, t: 4, b: 12), child: s.head),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: po(l: 20, r: 20, b: s.footer == null ? 16 + media.padding.bottom : 16),
                          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
                          child: s.child,
                        ),
                      ),
                      if (s.footer != null)
                        box(s.footer, bg: C.surface, border: topLine(), p: po(l: 20, r: 20, t: 12, b: keyboard > 0 || media.padding.bottom < 12 ? 12 : media.padding.bottom)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
