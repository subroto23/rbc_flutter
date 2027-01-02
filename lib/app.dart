import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/services/rbc_firebase_notification_service.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/core/theme/app_theme.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/auth/sign_in_screen.dart';
import 'package:rbc_flutter_professional/features/cast/screen_cast.dart';
import 'package:rbc_flutter_professional/features/shell/app_shell.dart';
import 'package:rbc_flutter_professional/features/update/app_update_gate.dart';
import 'package:rbc_flutter_professional/shared/widgets/pro_splash.dart';

class RbcApp extends StatelessWidget {
  const RbcApp({super.key});

  @override
  Widget build(BuildContext context) {
    ScreenCast.instance.listen();
    return ChangeNotifierProvider<AuthController>(
      create: (_) {
        final controller = AuthController();
        controller.bootstrap();
        return controller;
      },
      child: MaterialApp(
        navigatorKey: RbcFirebaseNotificationService.navigatorKey,
        debugShowCheckedModeBanner: false,
        title: 'RBC',
        theme: AppTheme.light,
        // যে পাতা নিজে ঠিক করে না, সেখানে নিচের বোতামগুলো (Back, Home) গাঢ় পটে সাদা; না হলে আগের পাতার রঙ থেকে যেত
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light.copyWith(systemNavigationBarColor: RbcColors.primary),
          child: AppUpdateGate(child: child!),
        ),
        home: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthController>(
      builder: (context, auth, _) {
        if (auth.isBootstrapping) {
          return const ProSplashScreen();
        }

        if (!auth.isAuthenticated) {
          return const SignInScreen();
        }

        return const AppShell();
      },
    );
  }
}