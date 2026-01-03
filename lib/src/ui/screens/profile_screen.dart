import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../viewmodels/auth_viewmodel.dart';
import '../../providers/auction_provider.dart';
import '../widgets/profile_header_widget.dart';
import '../widgets/auction_card_widget.dart';
import '../widgets/common_widgets.dart';
import '../../utils/constants.dart';
import '../../utils/snackbar_helper.dart';
import 'edit_profile_screen.dart';
import 'auction_detail_screen.dart';
import 'login_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final userAsync = ref.watch(currentUserProvider);
    final authService = ref.watch(authServiceProvider);
    final currentUser = authService.currentUser;

    if (currentUser == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.person_outline,
                size: 100,
                color: theme.colorScheme.primary.withOpacity(0.5),
              ),
              SizedBox(height: AppConstants.spacing24),
              Text(
                'Not Logged In',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: AppConstants.spacing16),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  );
                },
                child: const Text('Sign In'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        title: const Text('Profile'),
      ),
      body: SafeArea(
        child: userAsync.when(
          data: (user) {
            if (user == null) {
              return const Center(child: LoadingWidget());
            }

            final auctionsAsync = ref.watch(userAuctionsProvider(user.id));

            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // Profile Header
                SliverToBoxAdapter(
                  child: auctionsAsync.when(
                    data: (auctions) => ProfileHeader(
                      user: user,
                      onEditPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => EditProfileScreen(user: user),
                          ),
                        );
                      },
                      auctionsCount: auctions.length,
                    ),
                    loading: () => ProfileHeader(
                      user: user,
                      onEditPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => EditProfileScreen(user: user),
                          ),
                        );
                      },
                      auctionsCount: 0,
                    ),
                    error: (_, __) => ProfileHeader(
                      user: user,
                      onEditPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => EditProfileScreen(user: user),
                          ),
                        );
                      },
                      auctionsCount: 0,
                    ),
                  ),
                ),

                // Tab Bar
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.gavel,
                          color: theme.colorScheme.primary,
                          size: 24,
                        ),
                        SizedBox(width: AppConstants.spacing8),
                        Text(
                          'My Auctions',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Auctions List
                auctionsAsync.when(
                  data: (auctions) {
                    if (auctions.isEmpty) {
                      return SliverFillRemaining(
                        child: EmptyStateWidget(
                          icon: Icons.add_shopping_cart_outlined,
                          title: 'No Auctions Created',
                          message: 'Create your first auction to get started',
                          actionLabel: 'Create Auction',
                          onAction: () {
                            // Navigate to create auction
                          },
                        ),
                      );
                    }

                    final size = MediaQuery.of(context).size;
                    final crossAxisCount = size.width > 600 ? 3 : 2;

                    return SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      sliver: SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          childAspectRatio: 0.72,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final auction = auctions[index];
                          return AuctionCard(
                            auction: auction,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => AuctionDetailScreen(
                                    auctionId: auction.id,
                                  ),
                                ),
                              );
                            },
                          );
                        }, childCount: auctions.length),
                      ),
                    );
                  },
                  loading: () => const SliverFillRemaining(
                    child: LoadingWidget(message: 'Loading auctions...'),
                  ),
                  error: (error, stack) => SliverFillRemaining(
                    child: Center(child: Text('Error: $error')),
                  ),
                ),

                // Logout Button
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Logout'),
                            content: const Text(
                              'Are you sure you want to logout?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(context).pop(false),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(context).pop(true),
                                child: const Text('Logout'),
                              ),
                            ],
                          ),
                        );

                        if (confirmed == true && context.mounted) {
                          try {
                            final authViewModel = ref.read(
                              authViewModelProvider,
                            );
                            await authViewModel.signOut();
                            // Clear navigation stack
                            if (context.mounted) {
                              Navigator.of(
                                context,
                              ).popUntil((route) => route.isFirst);
                            }
                          } catch (e) {
                            if (context.mounted) {
                              SnackbarHelper.showError(
                                context,
                                'Logout failed: $e',
                              );
                            }
                          }
                        }
                      },
                      icon: const Icon(Icons.logout),
                      label: const Text('Logout'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.colorScheme.error,
                        side: BorderSide(color: theme.colorScheme.error),
                      ),
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: SizedBox(height: AppConstants.spacing24),
                ),
              ],
            );
          },
          loading: () => const Center(child: LoadingWidget()),
          error: (error, stack) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64),
                SizedBox(height: AppConstants.spacing16),
                Text('Error: $error'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
