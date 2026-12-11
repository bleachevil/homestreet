import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/app_brand.dart';
import 'features/auth/sign_in_screen.dart';
import 'features/onboarding/onboarding_screens.dart';
import 'features/shell/home_shell.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

class HomelifeApp extends StatelessWidget {
  const HomelifeApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: state,
      child: MaterialApp(
        title: AppBrand.displayName,
        theme: AppTheme.light(),
        routes: {
          '/': (ctx) => const _RootGate(),
          '/home': (ctx) => const HomeShell(),
        },
        initialRoute: '/',
      ),
    );
  }
}

class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!state.signedIn) return const SignInScreen();
    if (state.onboardingComplete && state.household != null) {
      return const HomeShell();
    }
    return const WelcomeScreen();
  }
}