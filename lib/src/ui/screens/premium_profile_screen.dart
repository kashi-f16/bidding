import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../viewmodels/auth_viewmodel.dart';
import '../../providers/auction_provider.dart';
import '../../services/auction_service.dart';
import '../../services/bid_service.dart';
import '../../models/app_user.dart';
import '../../models/auction_model.dart';
import '../theme/premium_theme.dart';
import '../widgets/premium_animations.dart';
import '../widgets/premium_auction_card.dart';
import '../widgets/premium_shimmer.dart';
import '../widgets/premium_empty_state.dart';
import '../widgets/premium_dialogs.dart';
import 'edit_profile_screen.dart';
import 'premium_auction_detail_screen.dart';
import 'premium_login_screen.dart';

class PremiumProfileScreen extends ConsumerWidget {
  const PremiumProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);
    final authService = ref.watch(authServiceProvider);
    final currentUser = authService.currentUser;

    if (currentUser == null) {
      return Scaffold(
        body: Container(
          decoration: BoxDecoration(gradient: PremiumTheme.primaryGradient),
          child: Center(
            child: SlideInAnimation(
              delay: const Duration(milliseconds: 200),
              child: Container(
                margin: const EdgeInsets.all(20),
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        gradient: PremiumTheme.primaryGradient,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.person_outline_rounded,
                        size: 40,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Not Logged In',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: PremiumTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Sign in to view your profile',
                      style: TextStyle(
                        fontSize: 14,
                        color: PremiumTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    BouncyTap(
                      onTap: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => const PremiumLoginScreen(),
                          ),
                        );
                      },
                      child: Container(
                        width: double.infinity,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: PremiumTheme.primaryGradient,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: PremiumTheme.primary.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'Sign In',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: PremiumTheme.background,
      body: SafeArea(
        child: userAsync.when(
          data: (user) {
            if (user == null) {
              return const Center(child: CircularProgressIndicator());
            }

            return _ProfileContent(user: user);
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(
            child: PremiumEmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Error Loading Profile',
              message: error.toString(),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileContent extends ConsumerWidget {
  final AppUser user;

  const _ProfileContent({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = MediaQuery.of(context).size;
    final auctionsAsync = ref.watch(userAuctionsProvider(user.id));

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // Profile Header with Gradient and User Info
        SliverToBoxAdapter(
          child: Container(
            height: 280,
            decoration: BoxDecoration(gradient: PremiumTheme.primaryGradient),
            child: Stack(
              children: [
                Positioned(
                  top: 16,
                  right: 16,
                  child: BouncyTap(
                    onTap: () => _showProfileMenu(context, ref),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.more_vert_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SlideInAnimation(
                        delay: const Duration(milliseconds: 100),
                        child: Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 4),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: user.photoUrl != null
                                ? CachedNetworkImage(
                                    imageUrl: user.photoUrl!,
                                    fit: BoxFit.cover,
                                    placeholder: (_, __) => const ShimmerBox(
                                      width: 100,
                                      height: 100,
                                    ),
                                    errorWidget: (_, __, ___) => Container(
                                      color: Colors.white.withOpacity(0.3),
                                      child: const Icon(
                                        Icons.person_rounded,
                                        size: 50,
                                        color: Colors.white,
                                      ),
                                    ),
                                  )
                                : Container(
                                    color: Colors.white.withOpacity(0.3),
                                    child: const Icon(
                                      Icons.person_rounded,
                                      size: 50,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SlideInAnimation(
                        delay: const Duration(milliseconds: 200),
                        child: Column(
                          children: [
                            Text(
                              user.name,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user.email,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.white70,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (user.bio != null && user.bio!.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 32,
                                ),
                                child: Text(
                                  user.bio!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.white70,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Stats Cards
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: auctionsAsync.when(
              data: (auctions) {
                final now = DateTime.now();
                return FutureBuilder<List<Map<String, dynamic>>>(
                  future: BidService().getUserBidsWithAuctions(user.id),
                  builder: (context, bidSnapshot) {
                    final bidCount = bidSnapshot.hasError
                        ? 0
                        : (bidSnapshot.data?.length ?? 0);
                    return StaggeredFadeIn(
                      index: 0,
                      delay: const Duration(milliseconds: 300),
                      child: _StatsCard(
                        auctionsCount: auctions.length,
                        activeCount: auctions
                            .where(
                              (a) =>
                                  a.status == AuctionStatus.active &&
                                  a.endTime.isAfter(now),
                            )
                            .length,
                        soldCount: auctions
                            .where(
                              (a) =>
                                  a.status == AuctionStatus.ended ||
                                  a.endTime.isBefore(now),
                            )
                            .length,
                        bidsCount: bidCount,
                      ),
                    );
                  },
                );
              },
              loading: () =>
                  const ShimmerBox(width: double.infinity, height: 100),
              error: (_, __) => _StatsCard(
                auctionsCount: 0,
                activeCount: 0,
                soldCount: 0,
                bidsCount: 0,
              ),
            ),
          ),
        ),

        // My Auctions Header
        SliverToBoxAdapter(
          child: SlideInAnimation(
            delay: const Duration(milliseconds: 400),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: PremiumTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.gavel_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'My Auctions',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: PremiumTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Auctions Grid
        auctionsAsync.when(
          data: (auctions) {
            if (auctions.isEmpty) {
              return SliverFillRemaining(
                hasScrollBody: false,
                child: PremiumEmptyState(
                  icon: Icons.add_shopping_cart_outlined,
                  title: 'No Auctions Created',
                  message: 'Create your first auction to get started',
                ),
              );
            }

            final crossAxisCount = size.width < 600
                ? 2
                : size.width < 900
                ? 3
                : 4;

            return SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  childAspectRatio: 0.72,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                delegate: SliverChildBuilderDelegate((context, index) {
                  final auction = auctions[index];
                  return StaggeredFadeIn(
                    index: index,
                    delay: const Duration(milliseconds: 50),
                    child: GestureDetector(
                      onLongPress: () =>
                          _showAuctionOptions(context, ref, auction, user.id),
                      child: PremiumAuctionCard(
                        auction: auction,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PremiumAuctionDetailScreen(
                                auctionId: auction.id,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                }, childCount: auctions.length),
              ),
            );
          },
          loading: () => SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.72,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) => const ShimmerBox(
                  width: double.infinity,
                  height: double.infinity,
                ),
                childCount: 4,
              ),
            ),
          ),
          error: (error, _) => SliverFillRemaining(
            hasScrollBody: false,
            child: PremiumEmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Error Loading Auctions',
              message: error.toString(),
            ),
          ),
        ),
      ],
    );
  }

  void _showAuctionOptions(
    BuildContext context,
    WidgetRef ref,
    AuctionModel auction,
    String userId,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              BouncyTap(
                onTap: () async {
                  Navigator.pop(context);
                  final confirmed = await PremiumConfirmDialog.show(
                    context,
                    title: 'Delete Auction',
                    message:
                        'Are you sure you want to delete this auction? This action cannot be undone.',
                    confirmText: 'Delete',
                    cancelText: 'Cancel',
                    isDangerous: true,
                  );

                  if (confirmed == true && context.mounted) {
                    try {
                      final auctionService = AuctionService();
                      await auctionService.deleteAuction(auction.id, userId);
                      if (context.mounted) {
                        PremiumSnackbar.show(
                          context,
                          message: 'Auction deleted successfully',
                          type: PremiumSnackbarType.success,
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        PremiumSnackbar.show(
                          context,
                          message: 'Failed to delete auction: $e',
                          type: PremiumSnackbarType.error,
                        );
                      }
                    }
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          color: Colors.red,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Text(
                        'Delete Auction',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _showProfileMenu(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              BouncyTap(
                onTap: () {
                  Navigator.pop(context);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => EditProfileScreen(user: user),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: PremiumTheme.primaryLight.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.edit_rounded,
                          color: PremiumTheme.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        'Edit Profile',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: PremiumTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              BouncyTap(
                onTap: () async {
                  Navigator.pop(context);
                  final confirmed = await PremiumConfirmDialog.show(
                    context,
                    title: 'Logout',
                    message: 'Are you sure you want to logout?',
                    confirmText: 'Logout',
                    cancelText: 'Cancel',
                    isDangerous: true,
                  );

                  if (confirmed == true && context.mounted) {
                    try {
                      final authViewModel = ref.read(authViewModelProvider);
                      await authViewModel.signOut();
                      // AuthWrapper will automatically navigate to login screen
                      // No manual navigation needed
                    } catch (e) {
                      if (context.mounted) {
                        PremiumSnackbar.show(
                          context,
                          message: 'Logout failed: $e',
                          type: PremiumSnackbarType.error,
                        );
                      }
                    }
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.logout_rounded,
                          color: Colors.red,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Text(
                        'Logout',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  final int auctionsCount;
  final int activeCount;
  final int soldCount;
  final int bidsCount;

  const _StatsCard({
    required this.auctionsCount,
    required this.activeCount,
    required this.soldCount,
    required this.bidsCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Expanded(
                child: _StatItem(
                  label: 'Total',
                  value: auctionsCount.toString(),
                  icon: Icons.inventory_2_outlined,
                  color: PremiumTheme.primary,
                ),
              ),
              Container(width: 1, height: 30, color: Colors.grey[200]),
              Expanded(
                child: _StatItem(
                  label: 'Active',
                  value: activeCount.toString(),
                  icon: Icons.local_fire_department_rounded,
                  color: const Color(0xFFFF9800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: Colors.grey[200]),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Expanded(
                child: _StatItem(
                  label: 'Sold',
                  value: soldCount.toString(),
                  icon: Icons.check_circle_outline_rounded,
                  color: const Color(0xFF4CAF50),
                ),
              ),
              Container(width: 1, height: 30, color: Colors.grey[200]),
              Expanded(
                child: _StatItem(
                  label: 'My Bids',
                  value: bidsCount.toString(),
                  icon: Icons.gavel_rounded,
                  color: const Color(0xFF9C27B0),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: PremiumTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 10, color: PremiumTheme.textSecondary),
        ),
      ],
    );
  }
}
