import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../viewmodels/auth_viewmodel.dart';
import '../../services/storage_service.dart';
import '../../services/local_image_service.dart';
import '../../utils/cross_platform_image.dart';
import '../../services/firestore_service.dart';
import '../../models/app_user.dart';
import '../widgets/premium_components.dart';
import '../theme/premium_theme.dart';
import '../../utils/validators.dart';
import '../../utils/snackbar_helper.dart';

class PremiumRegisterScreen extends ConsumerStatefulWidget {
  const PremiumRegisterScreen({super.key});

  @override
  ConsumerState<PremiumRegisterScreen> createState() =>
      _PremiumRegisterScreenState();
}

class _PremiumRegisterScreenState extends ConsumerState<PremiumRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _bioController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  CrossPlatformImage? _profileImage;
  final _localImageService = LocalImageService();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picked = await _localImageService.pickImage(
        context: context,
        source: ImageSource.gallery,
      );

      if (picked != null) {
        setState(() => _profileImage = picked);
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(context, 'Failed to pick image');
      }
    }
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Invalid Information'),
          content: const Text('Please fill all required fields correctly.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authViewModel = ref.read(authViewModelProvider);
      await authViewModel.register(
        _emailController.text.trim(),
        _passwordController.text,
        _nameController.text.trim(),
      );

      final authService = ref.read(authServiceProvider);
      final firebaseUser = authService.currentUser;

      if (firebaseUser == null) {
        throw Exception('User creation failed');
      }

      String? photoUrl;
      if (_profileImage != null) {
        try {
          photoUrl = await StorageService().uploadUserAvatar(
            firebaseUser.uid,
            _profileImage!,
          );
        } catch (e) {
          if (mounted) {
            SnackbarHelper.showWarning(context, 'Profile image upload failed');
          }
        }
      }

      final appUser = AppUser(
        id: firebaseUser.uid,
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim().isNotEmpty
            ? _phoneController.text.trim()
            : null,
        photoUrl: photoUrl,
        bio: _bioController.text.trim().isNotEmpty
            ? _bioController.text.trim()
            : null,
        createdAt: DateTime.now(),
      );

      final firestoreService = FirestoreService();
      await firestoreService.createOrUpdateUser(appUser);

      if (mounted) {
        SnackbarHelper.showSuccess(context, '🎉 Account created successfully!');
        // Keep loading state - AuthWrapper will handle navigation
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        print('[REGISTRATION ERROR] $e');
        SnackbarHelper.showError(
          context,
          'Registration failed: ${e.toString()}',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: PremiumTheme.background,
      appBar: AppBar(
        title: const Text('Create Account'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Profile Image Picker
                    Center(
                      child: GestureDetector(
                        onTap: _isLoading ? null : _pickImage,
                        child: Stack(
                          children: [
                            Container(
                              width: size.width * 0.25,
                              height: size.width * 0.25,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: _profileImage == null
                                    ? PremiumTheme.primaryGradient
                                    : null,
                                boxShadow: PremiumTheme.shadowPremiumCard,
                                image: _profileImage != null
                                    ? DecorationImage(
                                        image: getCrossPlatformImageProvider(
                                          _profileImage!,
                                        )!,
                                        fit: BoxFit.cover,
                                      )
                                    : null,
                              ),
                              child: _profileImage == null
                                  ? const Icon(
                                      Icons.person,
                                      size: 60,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                width: size.width * 0.075,
                                height: size.width * 0.075,
                                decoration: BoxDecoration(
                                  gradient: PremiumTheme.primaryGradient,
                                  shape: BoxShape.circle,
                                  boxShadow: PremiumTheme.shadowSmall,
                                ),
                                child: const Icon(
                                  Icons.camera_alt,
                                  size: 18,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        'Tap to add profile photo',
                        style: PremiumTheme.getTextTheme().bodySmall,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Name
                    PremiumTextField(
                      controller: _nameController,
                      label: 'Full Name',
                      hint: 'Enter your full name',
                      prefixIcon: Icons.person_outline,
                      validator: Validators.validateName,
                      enabled: !_isLoading,
                    ),
                    const SizedBox(height: 16),

                    // Email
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

                    // Phone (Optional)
                    PremiumTextField(
                      controller: _phoneController,
                      label: 'Phone (Optional)',
                      hint: 'Enter your phone number',
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      enabled: !_isLoading,
                    ),
                    const SizedBox(height: 16),

                    // Password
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
                          setState(() => _obscurePassword = !_obscurePassword);
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Confirm Password
                    PremiumTextField(
                      controller: _confirmPasswordController,
                      label: 'Confirm Password',
                      hint: 'Re-enter your password',
                      prefixIcon: Icons.lock_outline,
                      obscureText: _obscureConfirmPassword,
                      validator: (value) => Validators.validateConfirmPassword(
                        value,
                        _passwordController.text,
                      ),
                      enabled: !_isLoading,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirmPassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () {
                          setState(
                            () => _obscureConfirmPassword =
                                !_obscureConfirmPassword,
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Bio (Optional)
                    PremiumTextField(
                      controller: _bioController,
                      label: 'Bio (Optional)',
                      hint: 'Tell us about yourself',
                      prefixIcon: Icons.info_outline,
                      maxLines: 3,
                      maxLength: 200,
                      enabled: !_isLoading,
                    ),
                    const SizedBox(height: 24),

                    // Create Account Button
                    PremiumButton(
                      text: 'Create Account',
                      onPressed: _handleRegister,
                      isLoading: _isLoading,
                      icon: Icons.person_add,
                    ),
                    const SizedBox(height: 20),

                    // Sign In Link
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Already have an account? ',
                          style: PremiumTheme.getTextTheme().bodyMedium,
                        ),
                        TextButton(
                          onPressed: _isLoading
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: Text(
                            'Sign In',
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
    );
  }
}
