import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../theme/premium_theme.dart';
import 'premium_splash_screen.dart';
import 'main_shell.dart';
import 'premium_login_screen.dart';

/// Authentication wrapper that checks if user is logged in
/// and routes accordingly. This ensures login persistence.
class AuthWrapper extends ConsumerStatefulWidget {
  const AuthWrapper({super.key});

  @override
  ConsumerState<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends ConsumerState<AuthWrapper> {
  bool _hasShownSplash = false;

  @override
  Widget build(BuildContext context) {
    final authStateAsync = ref.watch(firebaseAuthStreamProvider);

    return authStateAsync.when(
      data: (user) {
        print('[AuthWrapper] User state: ${user?.uid ?? "null"}');

        // User is authenticated - show main app immediately
        if (user != null) {
          print('[AuthWrapper] Showing MainShell for user: ${user.uid}');
          return MainShell(key: ValueKey(user.uid));
        }

        // User is not authenticated
        print(
          '[AuthWrapper] User not authenticated, _hasShownSplash: $_hasShownSplash',
        );

        // Show splash only once on first load, then show login
        if (!_hasShownSplash) {
          // Schedule transition to login after splash
          Future.delayed(const Duration(milliseconds: 2000), () {
            if (mounted) {
              setState(() {
                _hasShownSplash = true;
              });
            }
          });
          return const PremiumSplashScreen();
        }

        return const PremiumLoginScreen();
      },
      loading: () {
        print('[AuthWrapper] Loading auth state...');
        return _buildLoadingScreen();
      },
      error: (error, stack) {
        print('[AuthWrapper] Auth error: $error');
        // On error, show login screen
        return const PremiumLoginScreen();
      },
    );
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(gradient: PremiumTheme.primaryGradient),
        child: const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
      ),
    );
  }
}
