import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:quick_actions/quick_actions.dart';
import 'package:rbc_flutter_professional/core/config/site_links.dart';
import 'package:rbc_flutter_professional/features/site/site_page.dart';

/// ফোনের হোম স্ক্রিনে অ্যাপের আইকন চেপে ধরলে যে শর্টকাট আসে; টেনে আলাদা আইকন হিসেবেও রাখা যায়।
class HomeShortcuts {
  HomeShortcuts._();

  static const _actions = QuickActions();
  static bool _listening = false;

  static Future<void> show(String? role, GlobalKey<NavigatorState> navigator) async {
    try {
      if (!_listening) {
        _listening = true;
        await _actions.initialize((path) {
          final state = navigator.currentState;
          if (state != null && path.startsWith('/')) {
            state.push(MaterialPageRoute<void>(builder: (_) => SitePage(path: path)));
          }
        });
      }
      await _actions.setShortcutItems([
        for (final link in [SiteLinks.panjika, SiteLinks.fund])
          if (link.visibleTo(role)) ShortcutItem(type: link.path, localizedTitle: link.title, icon: 'ic_launcher'),
      ]);
    } catch (e) {
      debugPrint('shortcuts: $e');
    }
  }
}
