import 'package:flutter/material.dart';

import '../../models/user.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../common/status_chip.dart';

/// User list item on the admin "Users" screen.
class UserCard extends StatelessWidget {
  final User user;
  final VoidCallback? onTap;
  final VoidCallback? onToggleActive;

  const UserCard({
    super.key,
    required this.user,
    this.onTap,
    this.onToggleActive,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: user.isActive
                        ? AppTheme.softGreen
                        : AppTheme.borderGrey,
                    child: Text(
                      user.initials,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: user.isActive
                            ? AppTheme.primaryGreen
                            : AppTheme.textGrey,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.textGrey,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user.phone,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.textGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusChip(
                    label: user.isActive ? 'Active' : 'Inactive',
                    color: user.isActive
                        ? AppTheme.primaryGreen
                        : AppTheme.dangerRed,
                    small: true,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _miniStat(
                      icon: Icons.location_on_outlined,
                      text: user.area,
                    ),
                  ),
                  Expanded(
                    child: _miniStat(
                      icon: Icons.scale_outlined,
                      text: Format.weight(user.totalWasteKg),
                    ),
                  ),
                  Expanded(
                    child: _miniStat(
                      icon: Icons.stars_outlined,
                      text: '${user.points} pts',
                    ),
                  ),
                ],
              ),
              if (onToggleActive != null) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: onToggleActive,
                  icon: Icon(
                    user.isActive
                        ? Icons.person_off_outlined
                        : Icons.person_add_alt_1_outlined,
                    size: 18,
                  ),
                  label: Text(
                    user.isActive ? 'Deactivate account' : 'Activate account',
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 40),
                    foregroundColor: user.isActive
                        ? AppTheme.dangerRed
                        : AppTheme.primaryGreen,
                    side: BorderSide(
                      color: user.isActive
                          ? AppTheme.dangerRed
                          : AppTheme.primaryGreen,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniStat({required IconData icon, required String text}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppTheme.primaryGreen),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.textDark,
            ),
          ),
        ),
      ],
    );
  }
}
