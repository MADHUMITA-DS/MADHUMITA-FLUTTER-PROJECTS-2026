import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../widgets/common/app_avatar.dart';
import '../../widgets/common/availability_list.dart';
import '../../widgets/common/skill_chip.dart';
import '../../widgets/common/adaptive_shell.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout?'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!context.mounted) return;
    Navigator.of(context)
      ..popUntil((route) => route.isFirst)
      ..pushReplacementNamed('/login');
    await context.read<AppState>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;
    if (user == null) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final isVolunteer = user.isVolunteer;
    final profile = isVolunteer ? state.volunteerById(user.uid) : null;
    final availability = isVolunteer ? state.availabilityFor(user.uid) : null;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Toggle theme',
            icon: Icon(
              state.themeMode == ThemeMode.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
            onPressed: () => state.setThemeMode(
              state.themeMode == ThemeMode.dark
                  ? ThemeMode.light
                  : ThemeMode.dark,
            ),
          ),
        ],
      ),
      body: WorkspaceCanvas(
        tone: WorkspaceTone.profile,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  AppAvatar(
                    name: user.name,
                    avatar: user.avatar,
                    radius: 42,
                    onTap: () => Navigator.of(context).pushNamed(
                      isVolunteer ? '/volunteer/profile' : '/profile-edit',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    user.name,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isVolunteer ? 'Volunteer' : 'Person Needing Help',
                      style: TextStyle(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _InfoTile(icon: Icons.email_outlined, value: user.email),
                  _InfoTile(icon: Icons.phone_outlined, value: user.phone),
                  _InfoTile(
                    icon: Icons.location_on_outlined,
                    value: user.location,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (isVolunteer && profile != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _IconTitle(
                      icon: Icons.workspace_premium_outlined,
                      title: 'Skills',
                    ),
                    const SizedBox(height: 10),
                    if (profile.skills.isEmpty)
                      Text(
                        'No skills added yet.',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final skill in profile.skills)
                            SkillChip(label: skill),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _IconTitle(icon: Icons.work_outline, title: 'Experience'),
                    const SizedBox(height: 10),
                    Text(
                      profile.experience.trim().isEmpty
                          ? 'Not specified yet.'
                          : profile.experience,
                      style: TextStyle(color: scheme.onSurface),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _IconTitle(icon: Icons.translate, title: 'Languages'),
                    const SizedBox(height: 10),
                    if (profile.languages.isEmpty)
                      Text(
                        'No languages added.',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final lang in profile.languages)
                            SkillChip(label: lang),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _IconTitle(
                      icon: Icons.event_available_outlined,
                      title: 'Availability',
                    ),
                    const SizedBox(height: 10),
                    AvailabilityList(entries: availability ?? const []),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          if (isVolunteer) ...[
            FilledButton.tonalIcon(
              onPressed: () =>
                  Navigator.of(context).pushNamed('/volunteer/profile'),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit Profile'),
            ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: () =>
                  Navigator.of(context).pushNamed('/volunteer/availability'),
              icon: const Icon(Icons.event_available_outlined),
              label: const Text('Set Availability'),
            ),
          ] else ...[
            FilledButton.tonalIcon(
              onPressed: () =>
                  Navigator.of(context).pushNamed('/profile-edit'),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit Profile'),
            ),
          ],
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).pushNamed('/change-password'),
            icon: const Icon(Icons.password),
            label: const Text('Change Password'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
            style: OutlinedButton.styleFrom(
              foregroundColor: scheme.error,
              side: BorderSide(color: scheme.error.withValues(alpha: 0.5)),
            ),
          ),
          const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon,
              size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

class _IconTitle extends StatelessWidget {
  const _IconTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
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
    );
  }
}