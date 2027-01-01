import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/home/day/day_scene.dart';
import 'package:rbc_flutter_professional/features/home/day/day_theme.dart';

/// হোমের উপরের কার্ড: পেছনে দিনের দৃশ্য, সামনে আগের লেখা ও বোতাম ([child])।
class DayHeader extends StatefulWidget {
  const DayHeader({super.key, required this.child, this.now});

  final Widget child;

  /// পরীক্ষার জন্য নির্দিষ্ট সময়
  final DateTime? now;

  @override
  State<DayHeader> createState() => _DayHeaderState();
}

class _DayHeaderState extends State<DayHeader> with WidgetsBindingObserver {
  late DayTheme theme = DayTheme.of(widget.now ?? DateTime.now());
  Timer? timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(const Duration(minutes: 1), (_) => _update());
  }

  void _update() {
    if (mounted) setState(() => theme = DayTheme.of(widget.now ?? DateTime.now()));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _update();
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const shadow = [Shadow(color: Color(0x99000000), blurRadius: 6, offset: Offset(0, 1))];
    Widget time(IconData icon, String label, String value) => Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: RbcColors.accent, shadows: shadow),
          const SizedBox(width: 5),
          Text('$label $value', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
        ]);
    return Container(
      decoration: BoxDecoration(
        color: RbcColors.primary,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [BoxShadow(color: RbcColors.primary.withValues(alpha: .18), blurRadius: 28, offset: const Offset(0, 14))],
      ),
      foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(26), border: Border.all(color: RbcColors.accent.withValues(alpha: .55))),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 172),
          child: Stack(children: [
            Positioned.fill(child: ExcludeSemantics(child: DayScene(theme: theme))),
            DefaultTextStyle.merge(
              style: const TextStyle(color: RbcColors.surface, shadows: shadow),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 26, 16, 44),
                child: FractionallySizedBox(
                  widthFactor: .62,
                  alignment: Alignment.topLeft,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(theme.greeting, style: const TextStyle(fontSize: 21, height: 1.3, fontWeight: FontWeight.w900)),
                    if (theme.occasion.isNotEmpty) Text(theme.occasion, style: const TextStyle(color: RbcColors.accent, fontSize: 13, height: 1.5, fontWeight: FontWeight.w800)),
                    Text(theme.date, style: const TextStyle(fontSize: 12.5, height: 1.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    time(Icons.wb_sunny_rounded, 'সূর্যোদয়', theme.sunrise),
                    time(Icons.wb_twilight_rounded, 'সূর্যাস্ত', theme.sunset),
                  ]),
                ),
              ),
            ),
          ]),
        ),
        Padding(padding: const EdgeInsets.all(16), child: widget.child),
      ]),
    );
  }
}
