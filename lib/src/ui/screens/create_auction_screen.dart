import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:image/image.dart' as img;

import '../../viewmodels/auth_viewmodel.dart';
import '../../providers/category_provider.dart';
import '../../services/firestore_service.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/custom_buttons.dart' as custom;
import '../../utils/validators.dart';
import '../../utils/snackbar_helper.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../utils/cross_platform_image.dart';

class CreateAuctionScreen extends ConsumerStatefulWidget {
  const CreateAuctionScreen({super.key});

  @override
  ConsumerState<CreateAuctionScreen> createState() =>
      _CreateAuctionScreenState();
}

class _CreateAuctionScreenState extends ConsumerState<CreateAuctionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _startingPriceController = TextEditingController();

  bool _isLoading = false;
  DateTime? _endTime;
  String? _selectedCategory;
  final List<CrossPlatformImage> _images = [];
  final _picker = ImagePicker();

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _startingPriceController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    if (_images.length >= 5) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Maximum Images Reached'),
          content: const Text(
            'You can upload a maximum of 5 images. Please remove an image to add a new one.',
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

    try {
      final pickedFiles = await _picker.pickMultiImage(
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );

      if (pickedFiles.isNotEmpty) {
        final crossImages = await Future.wait(
          pickedFiles.map((xFile) => CrossPlatformImage.fromXFile(xFile)),
        );
        setState(() {
          _images.addAll(crossImages);
          if (_images.length > 5) {
            _images.removeRange(5, _images.length);
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Image Limit Exceeded'),
                content: const Text(
                  'Only 5 images are allowed. Additional images were removed.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
            );
          }
        });
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(context, 'Failed to pick images: $e');
      }
    }
  }

  Future<void> _removeImage(int index) async {
    setState(() => _images.removeAt(index));
  }

  /// Compress image bytes to reduce size for Firestore storage
  Future<Uint8List> _compressImageBytes(Uint8List bytes) async {
    try {
      img.Image? image = img.decodeImage(bytes);
      if (image == null) return bytes;

      if (image.width > 800) {
        image = img.copyResize(image, width: 800);
      }

      final compressed = img.encodeJpg(image, quality: 75);
      return Uint8List.fromList(compressed);
    } catch (e) {
      return bytes;
    }
  }

  Future<void> _selectEndTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 7)),
      firstDate: now.add(const Duration(hours: 1)),
      lastDate: now.add(const Duration(days: 90)),
    );

    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );

      if (time != null && mounted) {
        final selectedDateTime = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        );

        if (selectedDateTime.isBefore(now.add(const Duration(hours: 1)))) {
          SnackbarHelper.showError(
            context,
            'End time must be at least 1 hour from now',
          );
          return;
        }

        setState(() => _endTime = selectedDateTime);
      }
    }
  }

  Future<void> _createAuction() async {
    if (!_formKey.currentState!.validate()) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Invalid Information'),
          content: const Text(
            'Please fill all required fields correctly. Title must be at least 5 characters, description at least 20 characters, and starting price must be valid.',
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

    if (_images.isEmpty) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Images Required'),
          content: const Text('Please add at least one image of your item.'),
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

    if (_selectedCategory == null) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Category Required'),
          content: const Text('Please select a category for your auction.'),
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

    if (_endTime == null) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('End Time Required'),
          content: const Text('Please select when your auction should end.'),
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
      final authService = ref.read(authServiceProvider);
      final currentUser = authService.currentUser;

      if (currentUser == null) {
        throw Exception('You must be logged in to create an auction');
      }

      // Convert images to compressed base64 (FREE - no Firebase Storage needed)
      final List<String> imageUrls = [];

      for (int i = 0; i < _images.length; i++) {
        try {
          // Read image bytes
          final bytes = await _images[i].getBytes();

          // Compress image to reduce size
          final compressed = await _compressImageBytes(bytes);

          // Convert to base64
          final base64String = base64Encode(compressed);

          // Create data URL that works on all platforms
          final dataUrl = 'data:image/jpeg;base64,$base64String';

          imageUrls.add(dataUrl);
        } catch (e) {
          // Skip failed images
        }
      }

      // Create auction document
      final startingPrice = double.parse(_startingPriceController.text);
      final keywords = _titleController.text
          .toLowerCase()
          .split(' ')
          .where((word) => word.length > 2)
          .toList();

      final auctionData = {
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'imageUrls': imageUrls,
        'startingPrice': startingPrice,
        'highestBid': startingPrice,
        'highestBidUser': null,
        'bidCount': 0,
        'keywords': keywords,
        'category': _selectedCategory!,
        'endTime': _endTime!,
        'createdAt': DateTime.now(),
        'createdBy': currentUser.uid,
        'status': 'active',
      };

      final firestoreService = FirestoreService();
      await firestoreService.createAuction(auctionData);

      if (mounted) {
        SnackbarHelper.showSuccess(context, 'Auction created successfully!');
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(context, 'Failed to create auction: $e');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categoriesAsync = ref.watch(categoriesStreamProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final isWeb = screenWidth > 600;
    final maxWidth = isWeb ? 800.0 : double.infinity;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Auction'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.all(isWeb ? 24 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Images Section
                    Text(
                      'Auction Images',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_images.isEmpty)
                      GestureDetector(
                        onTap: _isLoading ? null : _pickImages,
                        child: Container(
                          height: isWeb ? 300 : screenWidth * 0.5,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: theme.colorScheme.outline,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate_outlined,
                                size: 48,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Tap to add images',
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Maximum 5 images',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        height: 100,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _images.length + 1,
                          itemBuilder: (context, index) {
                            if (index == _images.length) {
                              return GestureDetector(
                                onTap: _images.length < 5 ? _pickImages : null,
                                child: Container(
                                  width: 100,
                                  margin: const EdgeInsets.only(right: 8),
                                  decoration: BoxDecoration(
                                    color: theme
                                        .colorScheme
                                        .surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: theme.colorScheme.outline,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.add,
                                    color: theme.colorScheme.primary,
                                    size: 28,
                                  ),
                                ),
                              );
                            }

                            return Container(
                              width: 100,
                              margin: const EdgeInsets.only(right: 8),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: CrossPlatformImageWidget(
                                      image: _images[index],
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      height: double.infinity,
                                    ),
                                  ),
                                  Positioned(
                                    top: 4,
                                    right: 4,
                                    child: GestureDetector(
                                      onTap: () => _removeImage(index),
                                      child: const CircleAvatar(
                                        radius: 12,
                                        backgroundColor: Colors.black54,
                                        child: Icon(
                                          Icons.close,
                                          size: 14,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      '${_images.length}/5 images',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Title
                    CustomTextField(
                      controller: _titleController,
                      label: 'Auction Title',
                      hint: 'Enter a descriptive title',
                      prefixIcon: Icons.title,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Title is required';
                        }
                        if (value.trim().length < 5) {
                          return 'Title must be at least 5 characters';
                        }
                        return null;
                      },
                      enabled: !_isLoading,
                    ),
                    const SizedBox(height: 12),

                    // Description
                    CustomTextField(
                      controller: _descriptionController,
                      label: 'Description',
                      hint: 'Describe your item in detail',
                      prefixIcon: Icons.description,
                      maxLines: 5,
                      maxLength: 500,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Description is required';
                        }
                        if (value.trim().length < 20) {
                          return 'Description must be at least 20 characters';
                        }
                        return null;
                      },
                      enabled: !_isLoading,
                    ),
                    const SizedBox(height: 12),

                    // Category
                    categoriesAsync.when(
                      data: (categories) {
                        final categoryNames = categories
                            .map((c) => c.name)
                            .toList();
                        return DropdownButtonFormField<String>(
                          initialValue: _selectedCategory,
                          decoration: InputDecoration(
                            labelText: 'Category',
                            prefixIcon: const Icon(Icons.category),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppConstants.borderRadius12,
                              ),
                            ),
                          ),
                          items: categoryNames.map((category) {
                            return DropdownMenuItem(
                              value: category,
                              child: Text(category),
                            );
                          }).toList(),
                          onChanged: _isLoading
                              ? null
                              : (value) {
                                  setState(() => _selectedCategory = value);
                                },
                          validator: (value) {
                            if (value == null)
                              return 'Please select a category';
                            return null;
                          },
                        );
                      },
                      loading: () => const CircularProgressIndicator(),
                      error: (_, __) => const Text('Failed to load categories'),
                    ),
                    const SizedBox(height: 12),

                    // Starting Price
                    CustomTextField(
                      controller: _startingPriceController,
                      label: 'Starting Price',
                      hint: 'Enter starting bid amount',
                      prefixIcon: Icons.attach_money,
                      keyboardType: TextInputType.number,
                      validator: Validators.validatePrice,
                      enabled: !_isLoading,
                    ),
                    const SizedBox(height: 12),

                    // End Time
                    GestureDetector(
                      onTap: _isLoading ? null : _selectEndTime,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: theme.colorScheme.outline.withOpacity(0.3),
                          ),
                          borderRadius: BorderRadius.circular(
                            AppConstants.borderRadius12,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.schedule,
                              color: theme.colorScheme.onSurface.withOpacity(
                                0.6,
                              ),
                            ),
                            SizedBox(width: AppConstants.spacing12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Auction End Time',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurface
                                          .withOpacity(0.6),
                                    ),
                                  ),
                                  SizedBox(height: AppConstants.spacing4),
                                  Text(
                                    _endTime != null
                                        ? Helpers.formatDateTime(_endTime!)
                                        : 'Tap to select',
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      color: _endTime != null
                                          ? theme.colorScheme.onSurface
                                          : theme.colorScheme.onSurface
                                                .withOpacity(0.5),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios, size: 16),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Create Button
                    SizedBox(
                      width: double.infinity,
                      child: custom.PrimaryButton(
                        text: 'Create Auction',
                        onPressed: _createAuction,
                        isLoading: _isLoading,
                        icon: Icons.gavel,
                      ),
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
