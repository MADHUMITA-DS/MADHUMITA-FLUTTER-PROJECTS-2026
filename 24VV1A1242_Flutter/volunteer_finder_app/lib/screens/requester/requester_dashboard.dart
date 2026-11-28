import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../widgets/common/animated_reveal.dart';
import '../../widgets/common/adaptive_shell.dart';
import '../../widgets/common/dashboard_section.dart';
import '../../widgets/common/dashboard_widgets.dart';

class RequesterDashboard extends StatelessWidget {
  const RequesterDashboard({super.key, required this.onNavigate});

  final void Function(int index) onNavigate;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;
    if (user == null) return const SizedBox.shrink();

    final volunteers = state.allVolunteers();
    final pending = state.requests.requestsByRequester(
      user.uid,
      status: 'pending',
    );
    final accepted = state.requests.requestsByRequester(
      user.uid,
      status: 'accepted',
    );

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
                        Navigator.of(context).pushNamed('/profile-edit'),
                  ),
                ),
                const SizedBox(height: 20),
                AnimatedReveal(
                  delay: const Duration(milliseconds: 80),
                  child: DashboardHero(
                    title: 'Make a difference today 💚',
                    message:
                        'Find a kind neighbour nearby and get the support you '
                        'need — help is closer than you think.',
                    icon: Icons.volunteer_activism_rounded,
                  ),
                ),
                const SizedBox(height: 18),
                AnimatedReveal(
                  delay: const Duration(milliseconds: 140),
                  child: Row(
                    children: [
                      Expanded(
                        child: StatTile(
                          icon: Icons.person_search_rounded,
                          value: '${volunteers.length}',
                          label: 'Available Volunteers',
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatTile(
                          icon: Icons.pending_actions_rounded,
                          value: '${pending.length}',
                          label: 'Pending Requests',
                          color: const Color(0xFFD97706),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AnimatedReveal(
                  delay: const Duration(milliseconds: 200),
                  child: Row(
                    children: [
                      Expanded(
                        child: StatTile(
                          icon: Icons.check_circle_outline_rounded,
                          value: '${accepted.length}',
                          label: 'Accepted Sessions',
                          color: const Color(0xFF16A34A),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatTile(
                          icon: Icons.chat_bubble_outline_rounded,
                          value: '${state.chatCount}',
                          label: 'Conversations',
                          color: const Color(0xFF7C3AED),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                const DashboardSection('Quick Actions'),
                const SizedBox(height: 12),
                AnimatedReveal(
                  delay: const Duration(milliseconds: 260),
                  child: QuickActionGrid(
                    children: [
                      QuickActionCard(
                        icon: Icons.person_search_rounded,
                        label: 'Find Volunteer',
                        description: 'Search skilled people nearby',
                        color: const Color(0xFF2563EB),
                        onTap: () => onNavigate(1),
                      ),
                      QuickActionCard(
                        icon: Icons.receipt_long_outlined,
                        label: 'My Requests',
                        description: 'Track your sessions',
                        color: const Color(0xFFEA580C),
                        onTap: () => onNavigate(2),
                      ),
                      QuickActionCard(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: 'Messages',
                        description: 'Continue conversations',
                        color: const Color(0xFF059669),
                        onTap: () => onNavigate(3),
                      ),
                      QuickActionCard(
                        icon: Icons.person_outline_rounded,
                        label: 'Profile',
                        description: 'Manage your account',
                        color: const Color(0xFF0891B2),
                        onTap: () => onNavigate(4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                const DashboardSection('Getting started'),
                const SizedBox(height: 4),
                AnimatedReveal(
                  delay: const Duration(milliseconds: 320),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '1.  Browse volunteers and filter by skill or location.\n'
                      '2.  Send a request for the help you need.\n'
                      '3.  Once accepted, chat to arrange the session.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            height: 1.7,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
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
}