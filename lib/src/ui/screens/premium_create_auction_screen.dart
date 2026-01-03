import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:image/image.dart' as img;

import '../../viewmodels/auth_viewmodel.dart';
import '../../providers/category_provider.dart';
import '../../services/local_image_service.dart';
import '../../services/firestore_service.dart';
import '../widgets/premium_components.dart';
import '../theme/premium_theme.dart';
import '../../utils/validators.dart';
import '../../utils/snackbar_helper.dart';
import '../../utils/cross_platform_image.dart';

class PremiumCreateAuctionScreen extends ConsumerStatefulWidget {
  const PremiumCreateAuctionScreen({super.key});

  @override
  ConsumerState<PremiumCreateAuctionScreen> createState() =>
      _PremiumCreateAuctionScreenState();
}

class _PremiumCreateAuctionScreenState
    extends ConsumerState<PremiumCreateAuctionScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _startingPriceController = TextEditingController();

  bool _isLoading = false;
  DateTime? _endTime;
  String? _selectedCategory;
  final List<CrossPlatformImage> _images = [];
  final _localImageService = LocalImageService();

  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
        );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _startingPriceController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    if (_images.length >= 5) {
      _showAlertDialog(
        'Maximum Images Reached',
        'You can upload a maximum of 5 images. Please remove an image to add a new one.',
      );
      return;
    }

    try {
      final remainingSlots = 5 - _images.length;
      final pickedFiles = await _localImageService.pickMultipleImages(
        context: context,
        maxImages: remainingSlots,
      );

      if (pickedFiles.isNotEmpty && mounted) {
        setState(() {
          _images.addAll(pickedFiles);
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
  /// Target: Keep images under 200KB each for better performance
  Future<Uint8List> _compressImageBytes(Uint8List bytes) async {
    try {
      // Decode image
      img.Image? image = img.decodeImage(bytes);
      if (image == null) return bytes;

      // Resize if too large (max 800px width for good quality/size balance)
      if (image.width > 800) {
        image = img.copyResize(image, width: 800);
      }

      // Encode as JPEG with compression (quality 75 = good balance)
      final compressed = img.encodeJpg(image, quality: 75);

      return Uint8List.fromList(compressed);
    } catch (e) {
      // Image compression failed, return original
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

  void _showAlertDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _createAuction() async {
    if (!_formKey.currentState!.validate()) {
      _showAlertDialog(
        'Invalid Information',
        'Please fill all required fields correctly. Title must be at least 5 characters, description at least 20 characters, and starting price must be valid.',
      );
      return;
    }

    if (_images.isEmpty) {
      _showAlertDialog(
        'Images Required',
        'Please add at least one image of your item.',
      );
      return;
    }

    if (_selectedCategory == null) {
      _showAlertDialog(
        'Category Required',
        'Please select a category for your auction.',
      );
      return;
    }

    if (_endTime == null) {
      _showAlertDialog(
        'End Time Required',
        'Please select an end time for your auction.',
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authService = ref.read(authServiceProvider);
      final currentUser = authService.currentUser;

      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      // Convert images to compressed base64 (FREE - no Firebase Storage needed)
      final List<String> imageUrls = [];

      for (int i = 0; i < _images.length; i++) {
        try {
          // Read image bytes
          final bytes = await _images[i].getBytes();

          // Compress image to reduce size (important for Firestore limits)
          final compressed = await _compressImageBytes(bytes);

          // Convert to base64
          final base64String = base64Encode(compressed);

          // Create data URL that works on all platforms
          final dataUrl = 'data:image/jpeg;base64,$base64String';

          imageUrls.add(dataUrl);
        } catch (e) {
          // Skip failed images
          continue;
        }
      }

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
        setState(() => _isLoading = false);
        SnackbarHelper.showSuccess(context, '🎉 Auction created successfully!');

        // Clear form fields
        _titleController.clear();
        _descriptionController.clear();
        _startingPriceController.clear();
        setState(() {
          _images.clear();
          _selectedCategory = null;
          _endTime = null;
        });

        // Navigate back
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted && Navigator.canPop(context)) {
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        SnackbarHelper.showError(
          context,
          'Failed to create auction. Please try again.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesStreamProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final isWeb = screenWidth > 600;

    return Scaffold(
      backgroundColor: PremiumTheme.background,
      appBar: AppBar(
        title: const Text('Create Auction'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: isWeb ? 800 : double.infinity,
            ),
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.all(isWeb ? 24 : 20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Images Section
                        PremiumCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      gradient: PremiumTheme.primaryGradient,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.image,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Product Images',
                                          style: PremiumTheme.getTextTheme()
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${_images.length}/5 images added',
                                          style: PremiumTheme.getTextTheme()
                                              .bodySmall
                                              ?.copyWith(
                                                color:
                                                    PremiumTheme.textSecondary,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              if (_images.isNotEmpty)
                                SizedBox(
                                  height: 100,
                                  child: ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    physics: const BouncingScrollPhysics(),
                                    itemCount: _images.length,
                                    itemBuilder: (context, index) {
                                      return Container(
                                        width: 100,
                                        height: 100,
                                        margin: const EdgeInsets.only(
                                          right: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          boxShadow: PremiumTheme.shadowSmall,
                                        ),
                                        child: Stack(
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              child: CrossPlatformImageWidget(
                                                image: _images[index],
                                                width: 100,
                                                height: 100,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                            Positioned(
                                              top: 4,
                                              right: 4,
                                              child: GestureDetector(
                                                onTap: () =>
                                                    _removeImage(index),
                                                child: Container(
                                                  width: 28,
                                                  height: 28,
                                                  decoration: BoxDecoration(
                                                    color: Colors.black54,
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(
                                                    Icons.close,
                                                    color: Colors.white,
                                                    size: 18,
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
                              if (_images.isNotEmpty)
                                const SizedBox(height: 12),
                              PremiumButton(
                                text: 'Add Images',
                                onPressed: _isLoading ? null : _pickImages,
                                icon: Icons.add_photo_alternate,
                                isGradient: false,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Title
                        PremiumTextField(
                          controller: _titleController,
                          label: 'Title',
                          hint: 'Enter auction title',
                          prefixIcon: Icons.title,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Title is required';
                            }
                            if (value.length < 5) {
                              return 'Title must be at least 5 characters';
                            }
                            return null;
                          },
                          enabled: !_isLoading,
                          maxLength: 100,
                        ),
                        const SizedBox(height: 16),

                        // Description
                        PremiumTextField(
                          controller: _descriptionController,
                          label: 'Description',
                          hint: 'Describe your item in detail',
                          prefixIcon: Icons.description,
                          maxLines: 5,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Description is required';
                            }
                            if (value.length < 20) {
                              return 'Description must be at least 20 characters';
                            }
                            return null;
                          },
                          enabled: !_isLoading,
                          maxLength: 1000,
                        ),
                        const SizedBox(height: 16),

                        // Category
                        categoriesAsync.when(
                          data: (categories) {
                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: PremiumTheme.shadowSmall,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.category,
                                        color: PremiumTheme.primary,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        'Category',
                                        style: PremiumTheme.getTextTheme()
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  DropdownButtonFormField<String>(
                                    initialValue: _selectedCategory,
                                    decoration: InputDecoration(
                                      hintText: 'Select a category',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: PremiumTheme.border,
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: PremiumTheme.border,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: PremiumTheme.primary,
                                          width: 2,
                                        ),
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 12,
                                          ),
                                    ),
                                    items: categories.map((category) {
                                      return DropdownMenuItem<String>(
                                        value: category.name,
                                        child: Text(category.name),
                                      );
                                    }).toList(),
                                    onChanged: _isLoading
                                        ? null
                                        : (String? value) {
                                            setState(
                                              () => _selectedCategory = value,
                                            );
                                          },
                                  ),
                                ],
                              ),
                            );
                          },
                          loading: () =>
                              const Center(child: CircularProgressIndicator()),
                          error: (err, stack) => Text('Error: $err'),
                        ),
                        const SizedBox(height: 16),

                        // Starting Price
                        PremiumTextField(
                          controller: _startingPriceController,
                          label: 'Starting Price',
                          hint: 'Enter starting price',
                          prefixIcon: Icons.attach_money,
                          keyboardType: TextInputType.number,
                          validator: (value) => Validators.validatePrice(value),
                          enabled: !_isLoading,
                        ),
                        const SizedBox(height: 16),

                        // End Time
                        PremiumCard(
                          onTap: _isLoading ? null : _selectEndTime,
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  gradient: PremiumTheme.primaryGradient,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.schedule,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'End Time',
                                      style: PremiumTheme.getTextTheme()
                                          .titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _endTime == null
                                          ? 'Tap to select'
                                          : '${_endTime!.day}/${_endTime!.month}/${_endTime!.year} at ${_endTime!.hour}:${_endTime!.minute.toString().padLeft(2, '0')}',
                                      style: PremiumTheme.getTextTheme()
                                          .bodyMedium
                                          ?.copyWith(
                                            color: _endTime == null
                                                ? PremiumTheme.textSecondary
                                                : PremiumTheme.textPrimary,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.arrow_forward_ios,
                                size: 16,
                                color: PremiumTheme.textSecondary,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Create Button
                        PremiumButton(
                          text: 'Create Auction',
                          onPressed: _createAuction,
                          isLoading: _isLoading,
                          icon: Icons.gavel,
                        ),
                        const SizedBox(height: 20),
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
