import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/auth/sign_in_screen.dart';
import 'package:rbc_flutter_professional/features/auth/user_model.dart';
import 'package:rbc_flutter_professional/features/home/widgets/site_shortcuts.dart';

import 'auth_test.dart' show FakeIdentity, MemoryStorage;

Future<void> pump(WidgetTester tester, String role, Widget child) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 640);
  addTearDown(tester.view.reset);
  final auth = AuthController(identity: FakeIdentity(), storage: MemoryStorage(), api: ApiClient(), register: (_) async {})
    ..user = AppUser(email: 'a@b.c', name: 'A', photo: '', token: 't', role: role);
  await tester.pumpWidget(ChangeNotifierProvider.value(value: auth, child: MaterialApp(home: child)));
}

void main() {
  testWidgets('members see panjika and fund on a small phone', (tester) async {
    await pump(tester, 'rbc', const Scaffold(body: SiteShortcuts()));
    expect(find.text('পঞ্জিকা'), findsOneWidget);
    expect(find.text('তহবিল'), findsOneWidget);
  });

  testWidgets('ordinary members see the programme instead of the fund', (tester) async {
    await pump(tester, 'user', const Scaffold(body: SiteShortcuts()));
    expect(find.text('তহবিল'), findsNothing);
    expect(find.text('কর্মসূচি'), findsOneWidget);
  });

  testWidgets('the sign-in screen fits a small phone', (tester) async {
    await pump(tester, 'user', const SignInScreen());
    expect(find.textContaining('ই-মেইল দিয়ে লগইন'), findsOneWidget);
    expect(find.text('লগইন ছাড়াই পঞ্জিকা দেখুন'), findsOneWidget);
  });
}
