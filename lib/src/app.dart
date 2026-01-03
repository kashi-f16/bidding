import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'ui/screens/auth_wrapper.dart';
import 'ui/screens/main_shell.dart';
import 'ui/theme/premium_theme.dart';

/// Development toggle: when true the app skips onboarding/auth and opens
/// the main application shell directly. Set to `false` to exercise onboarding
/// and auth flows. Tests and some CI expect the splash/onboarding flow to
/// run, so default to `false` here.
const bool kSkipAuth = false;

class App extends ConsumerStatefulWidget {
  const App({super.key});

  @override
  ConsumerState<App> createState() => _AppState();
}

class _AppState extends ConsumerState<App> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Sign out when app is paused/detached (user closes the app)
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      FirebaseAuth.instance.signOut();
      print('[APP] ✓ User signed out on app close');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EKS Bidding',
      debugShowCheckedModeBanner: false,
      theme: PremiumTheme.getLightTheme(),
      themeMode: ThemeMode.light,
      // AuthWrapper checks login state and routes accordingly
      home: kSkipAuth ? const MainShell() : const AuthWrapper(),
    );
  }
}
