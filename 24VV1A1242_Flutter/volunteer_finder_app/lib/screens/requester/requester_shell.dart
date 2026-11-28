import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_notification.dart';
import '../../state/app_state.dart';
import '../../widgets/common/adaptive_shell.dart';
import '../chat/chat_list_screen.dart';
import '../profile/profile_screen.dart';
import 'find_volunteers_screen.dart';
import 'my_requests_screen.dart';
import 'requester_dashboard.dart';

class RequesterShell extends StatefulWidget {
  const RequesterShell({super.key});

  @override
  State<RequesterShell> createState() => _RequesterShellState();
}

class _RequesterShellState extends State<RequesterShell> {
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
      roleLabel: 'Requester workspace',
      body: IndexedStack(
        index: _index,
        children: [
          RequesterDashboard(onNavigate: goTo),
          const FindVolunteersScreen(),
          MyRequestsScreen(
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
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_search_outlined),
          selectedIcon: Icon(Icons.person_search),
          label: 'Find',
        ),
        NavigationDestination(
          icon: Icon(Icons.receipt_long_outlined),
          selectedIcon: Icon(Icons.receipt_long),
          label: 'Requests',
        ),
        NavigationDestination(
          icon: Icon(Icons.chat_bubble_outline),
          selectedIcon: Icon(Icons.chat_bubble),
          label: 'Messages',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    );
  }
}
