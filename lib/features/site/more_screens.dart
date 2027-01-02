import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/auth/sign_in_screen.dart';
import 'package:rbc_flutter_professional/features/calculation/earn_list_screen.dart';
import 'package:rbc_flutter_professional/features/calculation/puja_history_screen.dart';
import 'package:rbc_flutter_professional/features/calculation/puja_pronami_screen.dart';
import 'package:rbc_flutter_professional/features/calculation/spend_list_screen.dart';
import 'package:rbc_flutter_professional/features/cast/screen_cast.dart';
import 'package:rbc_flutter_professional/features/events/upcoming_page.dart';
import 'package:rbc_flutter_professional/features/present/present_page.dart';
import 'package:rbc_flutter_professional/features/shell/app_shell.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:rbc_flutter_professional/features/videos/system_page.dart';

/// লগইনের লিংক: অ্যাপে লগইন করা থাকলে আবার লগইন চায় না, সরাসরি ভেতরে নিয়ে যায়।
class _LoginDoor extends StatefulWidget {
  const _LoginDoor(this.next);

  final String next;

  @override
  State<_LoginDoor> createState() => _LoginDoorState();
}

class _LoginDoorState extends State<_LoginDoor> {
  // খোলার সময়ই ঠিক হয়: এখানে লগইন শেষ হলে পর্দাটি নিজেই বন্ধ হয়
  late final bool _inside = context.read<AuthController>().isAuthenticated;

  @override
  Widget build(BuildContext context) {
    if (!_inside) return const SignInScreen(asPage: true);
    final next = widget.next;
    final login = RegExp(r'^/(login|signup|reset-password)');
    return (next.startsWith('/') && !next.startsWith('//') && !login.hasMatch(next) ? nativeScreen(next) : null) ?? const AppShell();
  }
}

/// ওয়েবের যে ঠিকানাগুলোর কাজ অ্যাপের আগের পর্দাগুলোই করে, আর ছোট পাতাগুলো।
Widget? moreScreen(List<String> parts, Uri uri) => switch (parts) {
      ['upcomming'] => const UpcomingPage(),
      ['system'] => const SystemPage(),
      ['present' || 'tv'] => PresentPage(code: uri.queryParameters['pair'] ?? ''),
      ['earn-view'] => const EarnListScreen(),
      ['spend-view'] => const SpendListScreen(),
      ['pujacada'] => const PujaPronamiScreen(),
      ['pujacada', final id] => PujaPronamiScreen(camp: id),
      ['pujacalculation', ...] => const PujaHistoryScreen(category: '', title: 'পূজার হিসাব'),
      ['login' || 'signup' || 'reset-password'] => TvPrivate(child: _LoginDoor(uri.queryParameters['next'] ?? '')),
      [] => const AppShell(),
      _ => null,
    };
