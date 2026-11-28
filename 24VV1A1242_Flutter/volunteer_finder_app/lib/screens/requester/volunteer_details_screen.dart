import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../widgets/common/app_avatar.dart';
import '../../widgets/common/availability_list.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/skill_chip.dart';

class VolunteerDetailsScreen extends StatelessWidget {
  const VolunteerDetailsScreen({super.key, required this.volunteerId});

  final String volunteerId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final profile = state.volunteerById(volunteerId);
    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Volunteer')),
        body: const EmptyState(
          icon: Icons.search_off,
          title: 'Volunteer Not Found',
          message: 'This volunteer may no longer be available.',
        ),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final entries = state.availabilityFor(volunteerId);
    final available = state.hasAvailability(volunteerId);

    return Scaffold(
      appBar: AppBar(title: const Text('Volunteer Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  AppAvatar(
                    name: profile.name,
                    avatar: profile.avatar,
                    radius: 42,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    profile.name,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.location_on_outlined,
                          size: 16, color: scheme.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(
                        profile.location,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (available)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF16A34A).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_user,
                              size: 16, color: Color(0xFF16A34A)),
                          SizedBox(width: 6),
                          Text(
                            'Currently Available',
                            style: TextStyle(
                              color: Color(0xFF15803D),
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Currently Unavailable',
                        style: TextStyle(
                          color: Colors.grey,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            icon: Icons.workspace_premium_outlined,
            title: 'Skills',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final skill in profile.skills) SkillChip(label: skill),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            icon: Icons.work_outline,
            title: 'Experience',
            child: Text(
              profile.experience.trim().isEmpty
                  ? 'Not specified yet.'
                  : profile.experience,
              style: TextStyle(color: scheme.onSurface),
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            icon: Icons.translate,
            title: 'Languages',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final lang in profile.languages) SkillChip(label: lang),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            icon: Icons.person_outline,
            title: 'About',
            child: Text(
              profile.about.trim().isEmpty ? 'No description yet.' : profile.about,
              style: TextStyle(color: scheme.onSurface, height: 1.45),
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            icon: Icons.event_available_outlined,
            title: 'Availability',
            child: AvailabilityList(entries: entries),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pushNamed(
              '/user/request-session',
              arguments: volunteerId,
            ),
            icon: const Icon(Icons.calendar_month),
            label: const Text('Request Session'),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}