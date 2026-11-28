import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/session_request.dart';
import '../../state/app_state.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/request_card.dart';
import '../../widgets/common/adaptive_shell.dart';

class MyRequestsScreen extends StatefulWidget {
  const MyRequestsScreen({super.key, required this.onOpenChat});

  final void Function(String requestId) onOpenChat;

  @override
  State<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends State<MyRequestsScreen> {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;
    if (user == null) return const SizedBox.shrink();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('My Requests'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Active'),
              Tab(text: 'Pending'),
              Tab(text: 'Rejected'),
            ],
          ),
        ),
        body: WorkspaceCanvas(
          tone: WorkspaceTone.requests,
          child: TabBarView(
            children: [
              _List(
                requests: state.requests.requestsByRequester(
                  user.uid,
                  status: 'accepted',
                ),
                onOpenChat: widget.onOpenChat,
                emptyIcon: Icons.event_available_outlined,
                emptyTitle: 'No Accepted Sessions',
                emptyMessage:
                    'When a volunteer accepts your request you can chat with them here.',
              ),
              _List(
                requests: state.requests.requestsByRequester(
                  user.uid,
                  status: 'pending',
                ),
                onOpenChat: widget.onOpenChat,
                emptyIcon: Icons.hourglass_empty,
                emptyTitle: 'No Pending Requests',
                emptyMessage:
                    'Requests you send while waiting for a response appear here.',
              ),
              _List(
                requests: state.requests.requestsByRequester(
                  user.uid,
                  status: 'rejected',
                ),
                onOpenChat: widget.onOpenChat,
                emptyIcon: Icons.cancel_outlined,
                emptyTitle: 'No Rejected Requests',
                emptyMessage: 'Rejected requests will appear here.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({
    required this.requests,
    required this.onOpenChat,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyMessage,
  });

  final List<SessionRequest> requests;
  final void Function(String requestId) onOpenChat;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) {
      return EmptyState(
        icon: emptyIcon,
        title: emptyTitle,
        message: emptyMessage,
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: requests.length,
      itemBuilder: (context, index) {
        final request = requests[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: RequestCard(
            request: request,
            otherName: request.volunteerName,
            showChatButton: request.isAccepted,
            onChat: () => onOpenChat(request.requestId),
            onTap: () => _openDetail(context, request),
          ),
        );
      },
    );
  }
}

void _openDetail(BuildContext context, SessionRequest request) {
  final state = context.read<AppState>();
  final chatId = state.requests.chatForRequest(request.requestId)?.chatId;
  Navigator.of(context).pushNamed(
    '/user/request-detail',
    arguments: {'requestId': request.requestId, 'chatId': chatId},
  );
}
