import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../viewmodels/auth_viewmodel.dart';
import '../../utils/constants.dart';
import '../../utils/snackbar_helper.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        final authService = ref.read(authServiceProvider);
        await authService.signOut();
        // Clear navigation stack
        if (context.mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      } catch (e) {
        if (context.mounted) {
          SnackbarHelper.showError(context, 'Logout failed: $e');
        }
      }
    }
  }

  Future<void> _showAboutDialog(BuildContext context) async {
    showAboutDialog(
      context: context,
      applicationName: 'EKS Bidding',
      applicationVersion: '1.0.0',
      applicationIcon: Icon(
        Icons.gavel,
        size: 48,
        color: Theme.of(context).colorScheme.primary,
      ),
      children: [
        const SizedBox(height: 16),
        const Text(
          'A complete, professional bidding platform built with Flutter and Firebase.',
        ),
        const SizedBox(height: 16),
        const Text(
          'Create auctions, place bids, and manage your profile in a modern, responsive interface.',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final currentUser = ref.watch(authServiceProvider).currentUser;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.all(AppConstants.spacing16),
        children: [
          // Account Section
          _SettingsSection(
            title: 'Account',
            children: [
              _SettingsTile(
                icon: Icons.person_outline,
                title: 'Account Information',
                subtitle: currentUser?.email ?? 'Not logged in',
                onTap: () {
                  SnackbarHelper.showInfo(
                    context,
                    'Go to Profile screen to edit your details',
                  );
                },
              ),
              _SettingsTile(
                icon: Icons.lock_outline,
                title: 'Privacy & Security',
                subtitle: 'Manage your account security',
                onTap: () {
                  SnackbarHelper.showInfo(
                    context,
                    'Privacy settings coming soon',
                  );
                },
              ),
            ],
          ),

          SizedBox(height: AppConstants.spacing24),

          // Notifications Section
          _SettingsSection(
            title: 'Notifications',
            children: [
              _SettingsTile(
                icon: Icons.notifications_outlined,
                title: 'Push Notifications',
                subtitle: 'Get notified about bids and auctions',
                trailing: Switch.adaptive(
                  value: true,
                  onChanged: (value) {
                    SnackbarHelper.showInfo(
                      context,
                      'Notification settings coming soon',
                    );
                  },
                ),
              ),
              _SettingsTile(
                icon: Icons.email_outlined,
                title: 'Email Notifications',
                subtitle: 'Receive updates via email',
                trailing: Switch.adaptive(
                  value: false,
                  onChanged: (value) {
                    SnackbarHelper.showInfo(
                      context,
                      'Email notifications coming soon',
                    );
                  },
                ),
              ),
            ],
          ),

          SizedBox(height: AppConstants.spacing24),

          // Support Section
          _SettingsSection(
            title: 'Support',
            children: [
              _SettingsTile(
                icon: Icons.help_outline,
                title: 'Help & FAQ',
                subtitle: 'Get answers to common questions',
                onTap: () {
                  SnackbarHelper.showInfo(context, 'FAQ coming soon');
                },
              ),
              _SettingsTile(
                icon: Icons.bug_report_outlined,
                title: 'Report a Problem',
                subtitle: 'Let us know about issues',
                onTap: () {
                  SnackbarHelper.showInfo(
                    context,
                    'Report feature coming soon',
                  );
                },
              ),
              _SettingsTile(
                icon: Icons.rate_review_outlined,
                title: 'Rate the App',
                subtitle: 'Share your feedback',
                onTap: () {
                  SnackbarHelper.showSuccess(
                    context,
                    'Thanks for your support!',
                  );
                },
              ),
            ],
          ),

          SizedBox(height: AppConstants.spacing24),

          // Legal Section
          _SettingsSection(
            title: 'Legal',
            children: [
              _SettingsTile(
                icon: Icons.description_outlined,
                title: 'Terms of Service',
                onTap: () {
                  SnackbarHelper.showInfo(context, 'Terms of Service');
                },
              ),
              _SettingsTile(
                icon: Icons.privacy_tip_outlined,
                title: 'Privacy Policy',
                onTap: () {
                  SnackbarHelper.showInfo(context, 'Privacy Policy');
                },
              ),
            ],
          ),

          SizedBox(height: AppConstants.spacing24),

          // About Section
          _SettingsSection(
            title: 'About',
            children: [
              _SettingsTile(
                icon: Icons.info_outline,
                title: 'About EKS Bidding',
                subtitle: 'Version 1.0.0',
                onTap: () => _showAboutDialog(context),
              ),
            ],
          ),

          SizedBox(height: AppConstants.spacing24),

          // Logout Button
          if (currentUser != null)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppConstants.spacing16),
              child: OutlinedButton.icon(
                onPressed: () => _confirmLogout(context, ref),
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                  side: BorderSide(color: theme.colorScheme.error),
                  padding: EdgeInsets.symmetric(
                    vertical: AppConstants.spacing16,
                  ),
                ),
              ),
            ),

          SizedBox(height: AppConstants.spacing24),

          // Version Info
          Center(
            child: Text(
              'EKS Bidding v1.0.0',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          SizedBox(height: AppConstants.spacing8),
          Center(
            child: Text(
              '© 2024 All rights reserved',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          SizedBox(height: AppConstants.spacing24),
        ],
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SettingsSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppConstants.spacing16,
            vertical: AppConstants.spacing8,
          ),
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppConstants.borderRadius12),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(
        title,
        style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          : null,
      trailing:
          trailing ??
          Icon(Icons.chevron_right, color: theme.colorScheme.onSurfaceVariant),
      onTap: onTap,
    );
  }
}
