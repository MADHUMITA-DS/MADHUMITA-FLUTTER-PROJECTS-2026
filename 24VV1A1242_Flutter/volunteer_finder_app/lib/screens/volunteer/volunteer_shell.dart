import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_notification.dart';
import '../../state/app_state.dart';
import '../../widgets/common/adaptive_shell.dart';
import '../chat/chat_list_screen.dart';
import '../profile/profile_screen.dart';
import 'volunteer_dashboard.dart';
import 'volunteer_requests_screen.dart';

class VolunteerShell extends StatefulWidget {
  const VolunteerShell({super.key});

  @override
  State<VolunteerShell> createState() => _VolunteerShellState();
}

class _VolunteerShellState extends State<VolunteerShell> {
  int _index = 0;
  StreamSubscription<AppNotification>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = AppState.instance.onNewNotification.listen(_onNotification);
  }

  void _onNotification(AppNotification notification) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                notification.type == 'chat'
                    ? Icons.chat_bubble_outline
                    : Icons.notifications_active_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notification.title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      notification.body,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    void goTo(int index) => setState(() => _index = index);

    return AdaptiveShell(
      index: _index,
      onChanged: goTo,
      roleLabel: 'Volunteer workspace',
      body: IndexedStack(
        index: _index,
        children: [
          VolunteerDashboard(onNavigate: goTo),
          VolunteerRequestsScreen(
            onOpenChat: (requestId) {
              final chatId = state.requests.chatForRequest(requestId)?.chatId;
              if (chatId != null) {
                Navigator.of(context).pushNamed('/chat', arguments: chatId);
              }
            },
          ),
          const ChatListScreen(),
          const ProfileScreen(),
        ],
      ),
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Badge.count(
            count: state.volunteerPendingCount,
            isLabelVisible: state.volunteerPendingCount > 0,
            child: const Icon(Icons.request_page_outlined),
          ),
          selectedIcon: Badge.count(
            count: state.volunteerPendingCount,
            isLabelVisible: state.volunteerPendingCount > 0,
            child: const Icon(Icons.request_page),
          ),
          label: 'Requests',
        ),
        NavigationDestination(
          icon: Badge.count(
            count: state.chatCount,
            isLabelVisible: state.chatCount > 0,
            child: const Icon(Icons.chat_bubble_outline),
          ),
          selectedIcon: Icon(Icons.chat_bubble),
          label: 'Messages',
        ),
        const NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    );
  }
}
