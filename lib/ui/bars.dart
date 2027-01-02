import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/shell/app_menu.dart';

/*
 * পুরো অ্যাপের একই উপরের ও নিচের বার: হোম, তহবিল, পঞ্জিকা, ড্যাশবোর্ড সবখানে এগুলোই বসে,
 * যাতে কোনো অংশকে আলাদা অ্যাপ মনে না হয়।
 */

/// বারের শিরোনামের লেখা; আগের ধাঁচের পাতার AppBar-ও এটিই নেয় (AppTheme)
TextStyle get barTitle => ts(18, lh: 25, w: 700, c: RbcColors.onDeep);

/// উপরের বার: বাঁয়ে ফেরত, শিরোনাম, ডানে কাজ ও সবশেষে মেনু।
class TopBar extends StatelessWidget {
  const TopBar({super.key, required this.title, this.subtitle, this.onBack, this.onMenu, this.menu = true, this.right = const []});

  final String title;
  final String? subtitle;
  final VoidCallback? onBack, onMenu;

  /// false হলে মেনুর বোতাম থাকে না (নিচের বারে মেনু থাকলে, বা লেখার পাতায়)
  final bool menu;
  final List<Widget> right;

  @override
  Widget build(BuildContext context) => box(
        SizedBox(
          height: kToolbarHeight,
          child: hs([
            if (onBack != null) BarBtn(Icons.arrow_back_rounded, 'ফিরে যান', onBack),
            ex(Padding(
              padding: pd(onBack == null ? 8 : 2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: barTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (truthy(subtitle)) T(subtitle!, s: 12, lh: 15, c: RbcColors.onDeep.withValues(alpha: .74), max: 1),
                ],
              ),
            )),
            ...right,
            if (menu) BarBtn(Icons.menu_rounded, 'মেনু', onMenu ?? () => openAppMenu(context)),
          ], gap: 2),
        ),
        bg: RbcColors.deep,
        p: po(l: 6, r: 6, t: MediaQuery.paddingOf(context).top),
      );
}

/// উপরের বারের একটি বোতাম
class BarBtn extends StatelessWidget {
  const BarBtn(this.icon, this.label, this.onTap, {super.key});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tap(onTap: onTap, label: label, child: SizedBox.square(dimension: 44, child: Center(child: Icon(icon, size: 24, color: RbcColors.onDeep))));
}

class NavItem {
  const NavItem(this.key, this.icon, this.label, this.onTap, {this.active = false, this.badge = 0, this.mark});

  /// [icon] আইকনের নাম (Ic)
  final String key, icon, label;
  final VoidCallback onTap;
  final bool active;
  final int badge;

  /// নামের আইকনের বদলে অন্য আইকন হলে, যে রং চাই তা দিয়ে
  final Widget Function(Color color, double size)? mark;

  Widget look(Color color, double size) => mark?.call(color, size) ?? Ic(icon, size: size, c: color);
}

/// নিচের বার
class BottomTabs extends StatelessWidget {
  const BottomTabs(this.tabs, {super.key});

  final List<NavItem> tabs;

  @override
  Widget build(BuildContext context) => box(
        Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.15,
              child: hs([
                for (final x in tabs)
                  ex(Semantics(
                    selected: x.active,
                    child: Tap(
                      onTap: x.onTap,
                      child: Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          Padding(
                            padding: po(t: 8, b: 7),
                            child: vs([
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                width: 58,
                                height: 30,
                                decoration: BoxDecoration(color: x.active ? RbcColors.accent : RbcColors.accent.withValues(alpha: 0), borderRadius: BorderRadius.circular(30)),
                                child: Center(child: x.look(x.active ? RbcColors.onAccent : RbcColors.onDeep, 22)),
                              ),
                              T(x.label, s: 12, lh: 17, w: 600, c: x.active ? RbcColors.accent : RbcColors.onDeep.withValues(alpha: .84), max: 1, align: TextAlign.center),
                            ], gap: 3, x: CrossAxisAlignment.center),
                          ),
                          if (x.badge > 0) Positioned(right: 10, top: 4, child: CountDot(x.badge)),
                        ],
                      ),
                    ),
                  )),
              ]),
            ),
          ),
        ),
        bg: RbcColors.deep,
        p: po(l: 4, r: 4, b: MediaQuery.viewPaddingOf(context).bottom),
      );
}

class CountDot extends StatelessWidget {
  const CountDot(this.count, {super.key, this.ring = false});

  final int count;
  final bool ring;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 18),
        padding: pd(4),
        decoration: BoxDecoration(color: tw('rose', 500), borderRadius: BorderRadius.circular(99), boxShadow: ring ? [BoxShadow(color: C.surface, spreadRadius: 2)] : null),
        child: T(bn(count), s: 10, lh: 18, w: 600, c: Colors.white, align: TextAlign.center),
      );
}
