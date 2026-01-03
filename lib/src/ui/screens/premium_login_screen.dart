import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../viewmodels/auth_viewmodel.dart';
import '../widgets/premium_components.dart';
import '../theme/premium_theme.dart';
import '../../utils/validators.dart';
import '../../utils/snackbar_helper.dart';
import 'premium_register_screen.dart';

class PremiumLoginScreen extends ConsumerStatefulWidget {
  const PremiumLoginScreen({super.key});

  @override
  ConsumerState<PremiumLoginScreen> createState() => _PremiumLoginScreenState();
}

class _PremiumLoginScreenState extends ConsumerState<PremiumLoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeIn,
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeOutCubic,
          ),
        );
    _animationController.forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    print('[LOGIN] Starting login process...');

    // Prevent login with empty fields
    if (_emailController.text.trim().isEmpty) {
      print('[LOGIN] Empty email field');
      SnackbarHelper.showError(context, 'Please enter your email');
      return;
    }

    if (_passwordController.text.isEmpty) {
      print('[LOGIN] Empty password field');
      SnackbarHelper.showError(context, 'Please enter your password');
      return;
    }

    if (!_formKey.currentState!.validate()) {
      print('[LOGIN] Form validation failed');
      return;
    }

    print('[LOGIN] Setting loading state to true');
    setState(() => _isLoading = true);

    try {
      print('[LOGIN] Attempting sign in for: ${_emailController.text.trim()}');
      final authViewModel = ref.read(authViewModelProvider);
      await authViewModel.signIn(
        _emailController.text.trim(),
        _passwordController.text,
      );
      print('[LOGIN] Sign in completed successfully');
      // Success - keep loading state, AuthWrapper will handle navigation
    } catch (e, stackTrace) {
      print('[LOGIN ERROR] Login failed: $e');
      print('[LOGIN ERROR] Stack trace: $stackTrace');
      if (mounted) {
        setState(() => _isLoading = false);
        SnackbarHelper.showError(context, 'Login failed: ${e.toString()}');
      }
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);

    try {
      final authViewModel = ref.read(authViewModelProvider);
      await authViewModel.signInWithGoogle();

      if (mounted) {
        SnackbarHelper.showSuccess(context, '🎉 Google sign-in successful!');
        // AuthWrapper will automatically navigate to MainShell when auth state changes
      }
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Google Sign-In Failed'),
            content: Text('$e'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PremiumTheme.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Logo with Gradient
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            gradient: PremiumTheme.primaryGradient,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: PremiumTheme.primary.withValues(
                                  alpha: 0.3,
                                ),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.gavel,
                            size: 40,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Welcome Text
                        Text(
                          'Welcome Back',
                          style: PremiumTheme.getTextTheme().displayMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Sign in to continue bidding on exclusive items',
                          style: PremiumTheme.getTextTheme().bodyMedium
                              ?.copyWith(color: PremiumTheme.textSecondary),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),

                        // Email Field
                        PremiumTextField(
                          controller: _emailController,
                          label: 'Email',
                          hint: 'Enter your email',
                          prefixIcon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                          validator: Validators.validateEmail,
                          enabled: !_isLoading,
                        ),
                        const SizedBox(height: 16),

                        // Password Field
                        PremiumTextField(
                          controller: _passwordController,
                          label: 'Password',
                          hint: 'Enter your password',
                          prefixIcon: Icons.lock_outline,
                          obscureText: _obscurePassword,
                          validator: Validators.validatePassword,
                          enabled: !_isLoading,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () {
                              setState(
                                () => _obscurePassword = !_obscurePassword,
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Forgot Password
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _isLoading
                                ? null
                                : () {
                                    SnackbarHelper.showInfo(
                                      context,
                                      'Forgot password feature coming soon!',
                                    );
                                  },
                            child: Text(
                              'Forgot Password?',
                              style: TextStyle(
                                color: PremiumTheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Login Button
                        PremiumButton(
                          text: 'Sign In',
                          onPressed: _handleLogin,
                          isLoading: _isLoading,
                          icon: Icons.login,
                        ),
                        const SizedBox(height: 20),

                        // Divider
                        Row(
                          children: [
                            Expanded(
                              child: Divider(color: PremiumTheme.divider),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Text(
                                'or',
                                style: PremiumTheme.getTextTheme().bodyMedium
                                    ?.copyWith(color: PremiumTheme.textMuted),
                              ),
                            ),
                            Expanded(
                              child: Divider(color: PremiumTheme.divider),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Google Sign-In Button
                        PremiumButton(
                          text: 'Sign in with Google',
                          onPressed: _isLoading ? null : _handleGoogleSignIn,
                          icon: Icons.g_mobiledata,
                          isOutlined: true,
                          isGradient: false,
                        ),
                        const SizedBox(height: 32),

                        // Sign Up Link
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Don't have an account? ",
                              style: PremiumTheme.getTextTheme().bodyMedium,
                            ),
                            TextButton(
                              onPressed: _isLoading
                                  ? null
                                  : () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const PremiumRegisterScreen(),
                                        ),
                                      );
                                    },
                              child: Text(
                                'Sign Up',
                                style: TextStyle(
                                  color: PremiumTheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
