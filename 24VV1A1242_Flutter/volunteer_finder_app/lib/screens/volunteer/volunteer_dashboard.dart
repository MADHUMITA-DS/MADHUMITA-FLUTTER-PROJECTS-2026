import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/design_system.dart';
import '../../models/session_request.dart';
import '../../state/app_state.dart';
import '../../widgets/common/animated_reveal.dart';
import '../../widgets/common/adaptive_shell.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/dashboard_section.dart';
import '../../widgets/common/dashboard_widgets.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/request_card.dart';

class VolunteerDashboard extends StatelessWidget {
  const VolunteerDashboard({super.key, required this.onNavigate});

  final void Function(int index) onNavigate;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;
    if (user == null) {
      return const SizedBox.shrink();
    }

    final profile = state.volunteerById(user.uid);
    final completion = profile?.completion ?? 0;
    final pending = state.requests.requestsByVolunteer(
      user.uid,
      status: 'pending',
    );
    final accepted = state.requests.requestsByVolunteer(
      user.uid,
      status: 'accepted',
    );
    final hours = state.totalAvailabilityHours(user.uid);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: WorkspaceCanvas(
        tone: WorkspaceTone.home,
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {},
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              children: [
                AnimatedReveal(
                  child: DashboardHeader(
                    name: user.name,
                    avatar: user.avatar,
                    notificationCount: state.unreadNotifications,
                    onNotifications: () =>
                        Navigator.of(context).pushNamed('/notifications'),
                    onAvatarTap: () =>
                        Navigator.of(context).pushNamed('/volunteer/profile'),
                  ),
                ),
                const SizedBox(height: 20),
                AnimatedReveal(
                  delay: const Duration(milliseconds: 80),
                  child: DashboardHero(
                    title: 'Make a difference today 💚',
                    message:
                        'Your kindness, skills and time can change someone’s day. '
                        'Here’s what’s happening around you.',
                    icon: Icons.diversity_3_rounded,
                  ),
                ),
                const SizedBox(height: 18),
                AnimatedReveal(
                  delay: const Duration(milliseconds: 140),
                  child: _CompletionCard(percent: completion),
                ),
                const SizedBox(height: 16),
                AnimatedReveal(
                  delay: const Duration(milliseconds: 200),
                  child: Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.request_page_outlined,
                          label: 'Pending Requests',
                          value: '${pending.length}',
                          color: const Color(0xFFD97706),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.check_circle_outline,
                          label: 'Accepted Sessions',
                          value: '${accepted.length}',
                          color: const Color(0xFF16A34A),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AnimatedReveal(
                  delay: const Duration(milliseconds: 260),
                  child: _StatCard(
                    icon: Icons.schedule_rounded,
                    label: 'Weekly Available Hours',
                    value: hours.toStringAsFixed(1),
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 24),
                const DashboardSection('Quick Actions'),
                const SizedBox(height: 12),
                AnimatedReveal(
                  delay: const Duration(milliseconds: 320),
                  child: QuickActionGrid(
                    children: [
                      QuickActionCard(
                        icon: Icons.edit_outlined,
                        label: 'Edit Profile',
                        description: 'Make your profile stand out',
                        color: const Color(0xFF0D9488),
                        onTap: () =>
                            Navigator.of(context).pushNamed('/volunteer/profile'),
                      ),
                      QuickActionCard(
                        icon: Icons.event_available_outlined,
                        label: 'Set Availability',
                        description: 'Choose when you can help',
                        color: const Color(0xFF0EA5E9),
                        onTap: () => Navigator.of(
                          context,
                        ).pushNamed('/volunteer/availability'),
                      ),
                      QuickActionCard(
                        icon: Icons.request_page_outlined,
                        label: 'View Requests',
                        description: 'Review incoming sessions',
                        color: const Color(0xFFD97706),
                        onTap: () => onNavigate(1),
                      ),
                      QuickActionCard(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: 'Messages',
                        description: 'Stay connected with people',
                        color: const Color(0xFF16A34A),
                        onTap: () => onNavigate(2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const DashboardSection('Recent Requests'),
                const SizedBox(height: 12),
                if (pending.isEmpty && accepted.isEmpty)
                  AppCard(
                    child: EmptyState(
                      icon: Icons.inbox_outlined,
                      title: 'No Session Requests',
                      message:
                          'When someone requests your help, it will appear here.',
                      actionText: 'Find Requests',
                      onAction: () => onNavigate(1),
                    ),
                  )
                else
                  for (final request in [...pending, ...accepted].take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AnimatedReveal(
                        delay: const Duration(milliseconds: 380),
                        child: RequestCard(
                          request: request,
                          otherName: request.requesterName,
                          onTap: () => _openRequest(context, request),
                        ),
                      ),
                    ),
                const SizedBox(height: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openRequest(BuildContext context, SessionRequest request) {
    final state = context.read<AppState>();
    final chatId = state.requests.chatForRequest(request.requestId)?.chatId;
    Navigator.of(context).pushNamed(
      '/volunteer/request-detail',
      arguments: {'requestId': request.requestId, 'chatId': chatId},
    );
  }
}

class _CompletionCard extends StatelessWidget {
  const _CompletionCard({required this.percent});
  final int percent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: AppColors.brandGradient,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.workspace_premium_outlined,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Profile Completion',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '$percent%',
                      style: TextStyle(
                        color: scheme.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: percent / 100,
                    minHeight: 7,
                    backgroundColor: scheme.surfaceContainerHighest,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  percent >= 100
                      ? 'Your profile is complete. Ready to help!'
                      : 'Complete your profile to get more session requests.',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return StatTile(icon: icon, value: value, label: label, color: color);
  }
}