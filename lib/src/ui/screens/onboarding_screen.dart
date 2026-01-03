import 'dart:async';
import 'package:flutter/material.dart';
import '../widgets/app_button.dart';
import '../../dev/dev_flags.dart';
import 'login_screen.dart';
import 'main_shell.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  Timer? _autoNav;

  @override
  void initState() {
    super.initState();
    // In sample/demo mode, auto-advance onboarding so tests and local
    // development go straight to the app without manual taps.
    if (kUseSampleData) {
      _autoNav = Timer(const Duration(milliseconds: 200), () {
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const MainShell()),
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _autoNav?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(),
            Container(
              height: 220,
              decoration: BoxDecoration(
                color: const Color(0xFFECECEC),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Center(
                child: Icon(Icons.gavel, size: 110, color: Color(0xFFEA4335)),
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'Welcome to EKS Bidding',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'Discover auctions, place bids and win great items — securely and in realtime',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
            const Spacer(),
            AppButton(
              label: 'Get started',
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              ),
              child: const Text('Skip'),
            ),
          ],
        ),
      ),
    );
  }
}

// Landing is handled by login / main shell routes now.
