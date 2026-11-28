import 'package:flutter/material.dart';

import '../../models/volunteer_profile.dart';
import '../../app/design_system.dart';
import 'app_avatar.dart';
import 'app_buttons.dart';
import 'app_card.dart';
import 'skill_chip.dart';

class VolunteerCard extends StatelessWidget {
  const VolunteerCard({
    super.key,
    required this.profile,
    this.available = true,
    this.hours = 0,
    this.onTap,
    this.onRequest,
    this.showRequestButton = true,
    this.rating,
  });

  final VolunteerProfile profile;
  final bool available;
  final double hours;
  final VoidCallback? onTap;
  final VoidCallback? onRequest;
  final bool showRequestButton;

  /// Optional 0–5 rating, shown as strict stars when provided.
  final double? rating;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    final skills = profile.skills.take(3).toList();

    return AnimatedCard(
      onTap: onTap,
      radius: AppRadii.lg,
      glow: AppColors.brand,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppAvatar(
                  name: profile.name,
                  avatar: profile.avatar,
                  radius: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.name,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              profile.location,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (available)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16A34A).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, size: 8, color: Color(0xFF16A34A)),
                        SizedBox(width: 4),
                        Text(
                          'Available',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF15803D),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (skills.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final skill in skills) SkillChip(label: skill),
                  if (profile.skills.length > 3)
                    SkillChip(label: '+${profile.skills.length - 3} more'),
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (profile.about.trim().isNotEmpty)
              Text(
                profile.about,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            if (profile.experience.trim().isNotEmpty ||
                hours > 0 ||
                rating != null) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  if (rating != null)
                    _MetaRow(icon: Icons.star_rounded, text: rating!.toStringAsFixed(1)),
                  if (hours > 0)
                    _MetaRow(
                      icon: Icons.schedule_rounded,
                      text: '${hours.toStringAsFixed(0)}h / week',
                    ),
                  if (profile.experience.trim().isNotEmpty)
                    _MetaRow(
                      icon: Icons.verified_user_outlined,
                      text: 'Trusted helper',
                    ),
                ],
              ),
            ],
            if (showRequestButton) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: 'View Profile',
                      icon: Icons.person_outline_rounded,
                      height: 44,
                      onPressed: onTap,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Request Help',
                      icon: Icons.calendar_month_rounded,
                      height: 44,
                      fontSize: 14,
                      onPressed: onRequest,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: scheme.onSurfaceVariant),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}