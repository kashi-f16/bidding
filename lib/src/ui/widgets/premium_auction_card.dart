import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show File;
import '../../models/auction_model.dart';
import '../../utils/helpers.dart';
import '../../services/auction_service.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../providers/auction_provider.dart';
import '../theme/premium_theme.dart';
import 'premium_dialogs.dart';

/// Premium Auction Card - Amazon-level quality
class PremiumAuctionCard extends ConsumerStatefulWidget {
  final AuctionModel auction;
  final VoidCallback onTap;

  const PremiumAuctionCard({
    super.key,
    required this.auction,
    required this.onTap,
  });

  @override
  ConsumerState<PremiumAuctionCard> createState() => _PremiumAuctionCardState();
}

class _PremiumAuctionCardState extends ConsumerState<PremiumAuctionCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.98,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  Future<void> _deleteAuction() async {
    final authService = ref.read(authServiceProvider);
    final userId = authService.currentUser?.uid;

    if (userId == null) return;

    // Confirm deletion
    final confirmed = await PremiumConfirmDialog.show(
      context,
      title: 'Delete Auction',
      message:
          'Are you sure you want to delete "${widget.auction.title}"? This action cannot be undone.',
      confirmText: 'Delete',
      cancelText: 'Cancel',
      isDangerous: true,
    );

    if (confirmed != true) return;

    try {
      final auctionService = AuctionService();
      await auctionService.deleteAuction(widget.auction.id, userId);

      // Refresh auction list
      if (mounted) {
        ref.invalidate(auctionsStreamProvider);

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Auction deleted successfully'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete auction: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Widget _buildImage(String imagePath) {
    // Check if it's a base64 data URL (most common for free tier)
    if (imagePath.startsWith('data:image')) {
      // Extract base64 data and decode
      final base64String = imagePath.split(',').last;
      final bytes = base64Decode(base64String);
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: PremiumTheme.surfaceDim,
            child: Icon(
              Icons.image_not_supported_outlined,
              size: 48,
              color: PremiumTheme.textMuted,
            ),
          );
        },
      );
    }

    // Check if it's a network URL (Firebase Storage, http/https)
    final isNetworkImage =
        imagePath.startsWith('http://') ||
        imagePath.startsWith('https://') ||
        imagePath.contains('firebasestorage.googleapis.com') ||
        imagePath.contains('firebasestorage.app');

    if (isNetworkImage) {
      // Network image from Firebase Storage or web URL
      return Image.network(
        imagePath,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            color: PremiumTheme.surfaceDim,
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: PremiumTheme.surfaceDim,
            child: Icon(
              Icons.image_not_supported_outlined,
              size: 48,
              color: PremiumTheme.textMuted,
            ),
          );
        },
      );
    } else {
      // Local file for mobile - fills entire space, no gaps
      if (kIsWeb) {
        // On Web, local files should have been converted
        return Container(
          color: PremiumTheme.surfaceDim,
          child: Icon(
            Icons.image_not_supported_outlined,
            size: 48,
            color: PremiumTheme.textMuted,
          ),
        );
      }

      return _buildMobileFileImage(imagePath);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) => _controller.forward();
  void _onTapUp(TapUpDetails details) => _controller.reverse();
  void _onTapCancel() => _controller.reverse();

  /// Build file image for mobile (avoid calling on Web)
  Widget _buildMobileFileImage(String imagePath) {
    final file = File(imagePath);
    if (file.existsSync()) {
      return Image.file(
        file,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: PremiumTheme.surfaceDim,
            child: Icon(
              Icons.image_not_supported_outlined,
              size: 48,
              color: PremiumTheme.textMuted,
            ),
          );
        },
      );
    } else {
      return Container(
        color: PremiumTheme.surfaceDim,
        child: Icon(
          Icons.image_not_supported_outlined,
          size: 48,
          color: PremiumTheme.textMuted,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isActive =
        widget.auction.status == AuctionStatus.active &&
        widget.auction.endTime.isAfter(DateTime.now());
    final timeRemaining = Helpers.getTimeRemaining(widget.auction.endTime);

    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onTap: widget.onTap,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          decoration: BoxDecoration(
            color: PremiumTheme.surface,
            borderRadius: BorderRadius.circular(PremiumTheme.radius16),
            boxShadow: PremiumTheme.shadowPremiumCard,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image Section with Hero Animation
              Expanded(
                child: Stack(
                  children: [
                    // Main Image
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(PremiumTheme.radius16),
                          topRight: Radius.circular(PremiumTheme.radius16),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(PremiumTheme.radius16),
                          topRight: Radius.circular(PremiumTheme.radius16),
                        ),
                        child: widget.auction.imageUrls.isNotEmpty
                            ? _buildImage(widget.auction.imageUrls[0])
                            : Container(
                                color: PremiumTheme.surfaceDim,
                                child: Icon(
                                  Icons.image_not_supported_outlined,
                                  size: 48,
                                  color: PremiumTheme.textMuted,
                                ),
                              ),
                      ),
                    ),

                    // Status Badge
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          gradient: isActive
                              ? const LinearGradient(
                                  colors: [
                                    Color(0xFF4CAF50),
                                    Color(0xFF66BB6A),
                                  ],
                                )
                              : const LinearGradient(
                                  colors: [
                                    Color(0xFF757575),
                                    Color(0xFF9E9E9E),
                                  ],
                                ),
                          borderRadius: BorderRadius.circular(
                            PremiumTheme.radius20,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          isActive ? 'LIVE' : 'ENDED',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),

                    // Delete Button (only for auction creator)
                    if (ref.watch(authServiceProvider).currentUser?.uid ==
                        widget.auction.createdBy)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: GestureDetector(
                          onTap: _deleteAuction,
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: Colors.red,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Content Section
              Padding(
                padding: const EdgeInsets.all(4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    Text(
                      widget.auction.title,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: PremiumTheme.textPrimary,
                        height: 1.1,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),

                    // Price Row
                    Row(
                      children: [
                        Icon(
                          Icons.gavel,
                          size: 11,
                          color: PremiumTheme.primary,
                        ),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            Helpers.formatCurrency(widget.auction.highestBid),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: PremiumTheme.primary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),

                    // Time & Bids Row
                    Row(
                      children: [
                        // Timer
                        if (isActive)
                          Expanded(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.access_time,
                                  size: 9,
                                  color: PremiumTheme.textSecondary,
                                ),
                                const SizedBox(width: 1),
                                Flexible(
                                  child: Text(
                                    timeRemaining,
                                    style: const TextStyle(
                                      fontSize: 8,
                                      fontWeight: FontWeight.w500,
                                      color: PremiumTheme.textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (isActive) const SizedBox(width: 2),

                        // Bid Count
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 3,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: PremiumTheme.primaryContainer,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.people_outline,
                                size: 8,
                                color: PremiumTheme.primary,
                              ),
                              const SizedBox(width: 1),
                              Text(
                                '${widget.auction.bidCount}',
                                style: TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w600,
                                  color: PremiumTheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
