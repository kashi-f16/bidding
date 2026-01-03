import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../models/app_user.dart';

class ProfileHeader extends StatelessWidget {
  final AppUser user;
  final VoidCallback? onEditPressed;
  final int? auctionsCount;
  final int? bidsCount;

  const ProfileHeader({
    super.key,
    required this.user,
    this.onEditPressed,
    this.auctionsCount,
    this.bidsCount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: EdgeInsets.all(AppConstants.spacing20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.colorScheme.primary,
            theme.colorScheme.primary.withOpacity(0.7),
          ],
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Profile Photo
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: theme.colorScheme.onPrimary,
                    width: 3,
                  ),
                ),
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: theme.colorScheme.surface,
                  backgroundImage: user.photoUrl != null
                      ? CachedNetworkImageProvider(user.photoUrl!)
                      : null,
                  child: user.photoUrl == null
                      ? Text(
                          Helpers.getInitials(user.name),
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
              ),
              SizedBox(width: AppConstants.spacing16),

              // User Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: theme.colorScheme.onPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: AppConstants.spacing4),
                    Text(
                      user.email,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onPrimary.withOpacity(0.9),
                      ),
                    ),
                    if (user.phone != null) ...[
                      SizedBox(height: AppConstants.spacing4),
                      Text(
                        user.phone!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onPrimary.withOpacity(0.8),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Edit Button
              if (onEditPressed != null)
                IconButton(
                  onPressed: onEditPressed,
                  icon: Icon(Icons.edit, color: theme.colorScheme.onPrimary),
                  style: IconButton.styleFrom(
                    backgroundColor: theme.colorScheme.onPrimary.withOpacity(
                      0.2,
                    ),
                  ),
                ),
            ],
          ),

          if (user.bio != null) ...[
            SizedBox(height: AppConstants.spacing16),
            Text(
              user.bio!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onPrimary.withOpacity(0.9),
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],

          // Stats
          if (auctionsCount != null || bidsCount != null) ...[
            SizedBox(height: AppConstants.spacing20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                if (auctionsCount != null)
                  _StatItem(
                    label: 'Auctions',
                    value: auctionsCount!.toString(),
                    theme: theme,
                  ),
                if (auctionsCount != null && bidsCount != null)
                  Container(
                    height: 40,
                    width: 1,
                    color: theme.colorScheme.onPrimary.withOpacity(0.3),
                  ),
                if (bidsCount != null)
                  _StatItem(
                    label: 'Bids',
                    value: bidsCount!.toString(),
                    theme: theme,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final ThemeData theme;

  const _StatItem({
    required this.label,
    required this.value,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.headlineMedium?.copyWith(
            color: theme.colorScheme.onPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: AppConstants.spacing4),
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onPrimary.withOpacity(0.8),
          ),
        ),
      ],
    );
  }
}
