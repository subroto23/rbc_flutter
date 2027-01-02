import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/core/theme/app_theme.dart';
import 'package:rbc_flutter_professional/core/theme/repaint.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/auth/user_model.dart';
import 'package:rbc_flutter_professional/features/shell/app_menu.dart';
import 'package:rbc_flutter_professional/ui/bars.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';

import 'auth_test.dart' show FakeIdentity, MemoryStorage;

/// একটাই সাইডবার (ডান দিক থেকে) আর একটাই লাইট/ডার্ক
void main() {
  Future<void> open(WidgetTester t, {required bool logout}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 1700);
    addTearDown(t.view.reset);
    C.pick(false);
    addTearDown(() => C.pick(false));
    final auth = AuthController(identity: FakeIdentity(), storage: MemoryStorage(), api: ApiClient(), register: (_) async {})
      ..user = AppUser(email: 'a@b.c', name: 'A', photo: '', token: 't', role: 'user');
    await t.pumpWidget(ChangeNotifierProvider.value(
      value: auth,
      child: ValueListenableBuilder(
        valueListenable: C.theme,
        builder: (_, __, ___) => MaterialApp(
          theme: AppTheme.now,
          themeAnimationDuration: Duration.zero,
          builder: (_, child) => ThemeRepaint(child: child!),
          home: Builder(
            builder: (c) => Scaffold(
              body: Column(children: [
                const TopBar(title: 'পাতা', menu: false),
                Builder(builder: (_) => Text('লেখা', style: TextStyle(color: RbcColors.primary))),
                TextButton(onPressed: () => openAppMenu(c, logout: logout), child: const Text('খোলো')),
              ]),
            ),
          ),
        ),
      ),
    ));
    await t.tap(find.text('খোলো'));
    await t.pumpAndSettle();
  }

  testWidgets('the menu sits on the right', (t) async {
    await open(t, logout: true);
    final box = t.getRect(find.descendant(of: find.byType(AppMenu), matching: find.byType(Material)).first);
    expect(box.right, 360);
    expect(box.left, greaterThan(30));
    expect(find.text('লগ আউট'), findsOneWidget);
  });

  testWidgets('the fund menu has the way home and no logout', (t) async {
    await open(t, logout: false);
    expect(find.text('লগ আউট'), findsNothing);
    expect(find.text('অ্যাপের হোম'), findsOneWidget);
  });

  testWidgets('one switch repaints everything that is open', (t) async {
    await open(t, logout: true);
    Color text() => t.widget<Text>(find.text('লেখা')).style!.color!;
    final before = text(), bar = RbcColors.deep;
    await t.tap(find.text('ডার্ক'));
    await t.pumpAndSettle();
    expect(C.dark, isTrue);
    expect(text(), isNot(before));
    expect(RbcColors.deep, isNot(bar));
    expect(Theme.of(t.element(find.text('লেখা'))).scaffoldBackgroundColor, RbcColors.surface);
  });

  test('no page keeps a drawer or a light/dark choice of its own', () {
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final s = f.readAsStringSync();
      expect(RegExp(r'\b(Drawer|endDrawer:|drawer:)').hasMatch(s), isFalse, reason: f.path);
    }
  });
}
