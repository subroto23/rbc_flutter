import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/services/rbc_firebase_notification_service.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/auth/user_model.dart';
import 'package:rbc_flutter_professional/features/fund/shell.dart';
import 'package:rbc_flutter_professional/features/auth/sign_in_screen.dart';
import 'package:rbc_flutter_professional/features/shell/app_drawer.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:rbc_flutter_professional/features/videos/system_page.dart';
import 'package:rbc_flutter_professional/ui/feedback.dart';

import 'auth_test.dart' show FakeIdentity, MemoryStorage;

void main() {
  testWidgets('a login link never asks a signed-in person to log in again', (tester) async {
    final auth = AuthController(identity: FakeIdentity(), storage: MemoryStorage(), api: ApiClient(), register: (_) async {})
      ..user = AppUser(email: 'a@b.c', name: 'A', photo: '', token: 't', role: 'user');
    await tester.pumpWidget(ChangeNotifierProvider.value(value: auth, child: MaterialApp(home: nativeScreen('/login?next=/system'))));
    expect(find.byType(SystemPage), findsOneWidget);
    expect(find.byType(SignInScreen), findsNothing);
    auth.user = null;
    await tester.pumpWidget(ChangeNotifierProvider.value(value: auth, child: MaterialApp(key: UniqueKey(), home: nativeScreen('/login'))));
    expect(find.byType(SignInScreen), findsOneWidget);
  });

  final menus = {
    'main menu': (bool _) => const AppDrawer(),
    'fund menu': (bool open) => SideDrawer(open: open, onClose: () {}, heading: 'তহবিল', sections: const []),
  };
  for (final MapEntry(key: name, value: menu) in menus.entries) {
    testWidgets('$name: logout is pink and asks first', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 1600);
      addTearDown(tester.view.reset);
      final auth = AuthController(identity: FakeIdentity(), storage: MemoryStorage(), api: ApiClient(), register: (_) async {})
        ..user = AppUser(email: 'a@b.c', name: 'A', photo: '', token: 't', role: 'user');
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: auth,
        child: MaterialApp(
          navigatorKey: RbcFirebaseNotificationService.navigatorKey,
          home: const Scaffold(body: Text('home')),
        ),
      ));
      final open = ValueNotifier(false);
      RbcFirebaseNotificationService.navigatorKey.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => Scaffold(body: ValueListenableBuilder(valueListenable: open, builder: (_, v, __) => menu(v))),
      ));
      await tester.pumpAndSettle();
      open.value = true;
      await tester.pumpAndSettle();

      await tester.tap(find.text('লগ আউট'));
      await tester.pumpAndSettle();
      expect(find.text('লগ আউট করবেন?'), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) =>
            (w is Container && w.decoration is BoxDecoration && (w.decoration! as BoxDecoration).color == logoutPink) ||
            (w is DecoratedBox && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).color == logoutPink) ||
            (w is Material && w.color == logoutPink)),
        findsAtLeastNWidgets(2),
      );
      await tester.tap(find.text('বাতিল'));
      await tester.pumpAndSettle();
      expect(auth.isAuthenticated, isTrue);

      await tester.tap(find.text('লগ আউট'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('হ্যাঁ, লগ আউট'));
      await tester.pumpAndSettle();
      expect(auth.isAuthenticated, isFalse);
      expect(find.text('home'), findsOneWidget);
    });
  }
}
