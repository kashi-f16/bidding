import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_user.dart';
import '../../services/local_image_service.dart';
import '../../services/firestore_service.dart';
import '../../services/storage_service.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/custom_buttons.dart' as custom;
import '../../utils/validators.dart';
import '../../utils/snackbar_helper.dart';
import '../../utils/constants.dart';
import '../../utils/cross_platform_image.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  final AppUser user;

  const EditProfileScreen({super.key, required this.user});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _bioController;

  bool _isLoading = false;
  CrossPlatformImage? _newProfileImage;
  final _localImageService = LocalImageService();
  final _storageService = StorageService();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _emailController = TextEditingController(text: widget.user.email);
    _phoneController = TextEditingController(text: widget.user.phone ?? '');
    _bioController = TextEditingController(text: widget.user.bio ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picked = await _localImageService.pickImage(context: context);

      if (picked != null && mounted) {
        setState(() => _newProfileImage = picked);
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(context, 'Failed to pick image: $e');
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Invalid Information'),
          content: const Text(
            'Please check that all required fields are filled correctly.',
          ),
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
      String? photoUrl = widget.user.photoUrl;

      // Upload to Firebase Storage for both platforms
      if (_newProfileImage != null) {
        photoUrl = await _storageService.uploadUserAvatar(
          widget.user.id,
          _newProfileImage!,
        );
      }

      final updatedUser = widget.user.copyWith(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim().isNotEmpty
            ? _phoneController.text.trim()
            : null,
        bio: _bioController.text.trim().isNotEmpty
            ? _bioController.text.trim()
            : null,
        photoUrl: photoUrl,
        updatedAt: DateTime.now(),
      );

      final firestoreService = FirestoreService();
      await firestoreService.createOrUpdateUser(updatedUser);

      if (mounted) {
        SnackbarHelper.showSuccess(context, 'Profile updated successfully!');
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(context, 'Failed to update profile: $e');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.all(AppConstants.spacing16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: GestureDetector(
                    onTap: _isLoading ? null : _pickImage,
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: MediaQuery.of(context).size.width * 0.12,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          backgroundImage: _newProfileImage != null
                              ? getCrossPlatformImageProvider(
                                  _newProfileImage!,
                                )!
                              : (widget.user.photoUrl != null
                                        ? NetworkImage(widget.user.photoUrl!)
                                        : null)
                                    as ImageProvider?,
                          child:
                              _newProfileImage == null &&
                                  widget.user.photoUrl == null
                              ? Icon(
                                  Icons.person,
                                  size: 60,
                                  color: theme.colorScheme.onPrimaryContainer,
                                )
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: CircleAvatar(
                            radius: MediaQuery.of(context).size.width * 0.035,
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
                    'Tap to change photo',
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
                  hint: 'Email cannot be changed',
                  prefixIcon: Icons.email_outlined,
                  enabled: false,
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
                  controller: _bioController,
                  label: 'Bio (Optional)',
                  hint: 'Tell us about yourself',
                  prefixIcon: Icons.info_outline,
                  maxLines: 4,
                  maxLength: 200,
                  enabled: !_isLoading,
                ),
                SizedBox(height: AppConstants.spacing16),

                SizedBox(
                  width: double.infinity,
                  child: custom.PrimaryButton(
                    text: 'Save Changes',
                    onPressed: _saveProfile,
                    isLoading: _isLoading,
                    icon: Icons.check,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
