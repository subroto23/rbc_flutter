import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/auth/sign_in_screen.dart';
import 'package:rbc_flutter_professional/features/calculation/earn_list_screen.dart';
import 'package:rbc_flutter_professional/features/calculation/puja_history_screen.dart';
import 'package:rbc_flutter_professional/features/calculation/puja_pronami_screen.dart';
import 'package:rbc_flutter_professional/features/calculation/spend_list_screen.dart';
import 'package:rbc_flutter_professional/features/cast/screen_cast.dart';
import 'package:rbc_flutter_professional/features/events/upcoming_page.dart';
import 'package:rbc_flutter_professional/features/present/present_page.dart';
import 'package:rbc_flutter_professional/features/shell/app_shell.dart';
import 'package:rbc_flutter_professional/features/videos/system_page.dart';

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
      ['login' || 'signup' || 'reset-password'] => const TvPrivate(child: SignInScreen(asPage: true)),
      [] => const AppShell(),
      _ => null,
    };
