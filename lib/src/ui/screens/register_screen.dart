import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../viewmodels/auth_viewmodel.dart';
import '../../services/storage_service.dart';
import '../../services/local_image_service.dart';
import '../../utils/cross_platform_image.dart';
import '../../services/firestore_service.dart';
import '../../models/app_user.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/custom_buttons.dart' as custom;
import '../../utils/validators.dart';
import '../../utils/snackbar_helper.dart';
import '../../utils/constants.dart';
import 'main_shell.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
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
        SnackbarHelper.showError(context, 'Failed to pick image: $e');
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
        SnackbarHelper.showSuccess(context, 'Registration successful!');
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const MainShell()));
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(context, 'Registration failed: $e');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width < 600;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('Create Account'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.all(
              isSmallScreen ? AppConstants.spacing16 : AppConstants.spacing20,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: GestureDetector(
                        onTap: _isLoading ? null : _pickImage,
                        child: Stack(
                          children: [
                            CircleAvatar(
                              radius: size.width * 0.12,
                              backgroundColor:
                                  theme.colorScheme.primaryContainer,
                              backgroundImage: _profileImage != null
                                  ? getCrossPlatformImageProvider(
                                      _profileImage!,
                                    )!
                                  : null,
                              child: _profileImage == null
                                  ? Icon(
                                      Icons.person,
                                      size: 60,
                                      color:
                                          theme.colorScheme.onPrimaryContainer,
                                    )
                                  : null,
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: CircleAvatar(
                                radius: size.width * 0.035,
                                backgroundColor: theme.colorScheme.primary,
                                child: Icon(
                                  Icons.camera_alt,
                                  size: 20,
                                  color: theme.colorScheme.onPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: AppConstants.spacing8),
                    Center(
                      child: Text(
                        'Tap to add profile photo',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ),
                    SizedBox(height: AppConstants.spacing16),

                    CustomTextField(
                      controller: _nameController,
                      label: 'Full Name',
                      hint: 'Enter your full name',
                      prefixIcon: Icons.person_outline,
                      validator: Validators.validateName,
                      enabled: !_isLoading,
                    ),
                    SizedBox(height: AppConstants.spacing16),

                    CustomTextField(
                      controller: _emailController,
                      label: 'Email',
                      hint: 'Enter your email',
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: Validators.validateEmail,
                      enabled: !_isLoading,
                    ),
                    SizedBox(height: AppConstants.spacing16),

                    CustomTextField(
                      controller: _phoneController,
                      label: 'Phone (Optional)',
                      hint: 'Enter your phone number',
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      enabled: !_isLoading,
                    ),
                    SizedBox(height: AppConstants.spacing16),

                    CustomTextField(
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
                    SizedBox(height: AppConstants.spacing16),

                    CustomTextField(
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
                    SizedBox(height: AppConstants.spacing16),

                    CustomTextField(
                      controller: _bioController,
                      label: 'Bio (Optional)',
                      hint: 'Tell us about yourself',
                      prefixIcon: Icons.info_outline,
                      maxLines: 3,
                      maxLength: 200,
                      enabled: !_isLoading,
                    ),
                    SizedBox(height: AppConstants.spacing16),

                    custom.PrimaryButton(
                      text: 'Create Account',
                      onPressed: _handleRegister,
                      isLoading: _isLoading,
                      icon: Icons.person_add,
                    ),
                    SizedBox(height: AppConstants.spacing16),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Already have an account? ',
                          style: theme.textTheme.bodyMedium,
                        ),
                        TextButton(
                          onPressed: _isLoading
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: Text(
                            'Sign In',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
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
