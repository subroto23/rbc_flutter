// Temporary: walks through the app by itself on an emulator, logged out, for pictures. Never merged.
import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/services/rbc_firebase_notification_service.dart';
import 'package:rbc_flutter_professional/features/fund/fund_list.dart';
import 'package:rbc_flutter_professional/features/profile/profile_screen.dart';
import 'package:rbc_flutter_professional/features/update/app_update_screen.dart';
import 'package:rbc_flutter_professional/features/shell/app_shell.dart';
import 'package:rbc_flutter_professional/features/site/site_page.dart';
import 'package:rbc_flutter_professional/main.dart' as app;
import 'package:rbc_flutter_professional/shared/screens/in_app_webview_screen.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:rbc_flutter_professional/ui/html_editor.dart';

NavigatorState get nav => RbcFirebaseNotificationService.navigatorKey.currentState!;
Future<void> wait(num s) => Future<void>.delayed(Duration(milliseconds: (s * 1000).round()));
Future<void> shot(String name, [num settle = 2]) async {
  await wait(settle);
  // ignore: avoid_print
  print('LOOK shot $name dark=${C.dark}');
  await wait(5);
}

int _pointer = 900;
Future<void> tap(Object what) async {
  Element? hit;
  void walk(Element e) {
    final w = e.widget;
    if (w is Offstage && w.offstage) return;
    if ((w is Text && w.data == what) || (w is Icon && w.icon == what)) hit = e;
    e.visitChildren(walk);
  }

  walk(WidgetsBinding.instance.rootElement!);
  if (hit == null) {
    // ignore: avoid_print
    return print('LOOK MISSING $what');
  }
  final box = hit!.renderObject! as RenderBox, at = box.localToGlobal(box.size.center(Offset.zero)), p = _pointer++;
  GestureBinding.instance.handlePointerEvent(PointerDownEvent(pointer: p, position: at));
  await wait(.08);
  GestureBinding.instance.handlePointerEvent(PointerUpEvent(pointer: p, position: at));
  await wait(1);
}

void push(Widget w) => unawaited(nav.push(MaterialPageRoute<void>(builder: (_) => w)));

Future<void> main() async {
  FlutterError.onError = (d) => print('LOOK ERROR ${d.exceptionAsString().split('\n').first}'); // ignore: avoid_print
  unawaited(app.main());
  await wait(15);
  try {
    C.pick(false);
    push(const FundListPage());
    await shot('fund-light', 7);
    await tap(Icons.menu_rounded);
    await shot('fund-menu-light');
    C.toggle();
    await shot('fund-menu-dark');
    nav.pop();
    await shot('fund-dark');
    push(const AppUpdateScreen());
    await shot('update-dark', 5);
    nav.pop();
    push(const ProfileScreen());
    await shot('profile-dark', 4);
  } catch (e) {
    print('LOOK ERROR tour stopped: $e'); // ignore: avoid_print
  }
  print('LOOK done'); // ignore: avoid_print
}
