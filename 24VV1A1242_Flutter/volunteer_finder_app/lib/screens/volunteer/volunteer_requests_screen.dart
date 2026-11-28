import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/session_request.dart';
import '../../state/app_state.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/request_card.dart';
import '../../widgets/common/adaptive_shell.dart';

class VolunteerRequestsScreen extends StatefulWidget {
  const VolunteerRequestsScreen({super.key, required this.onOpenChat});

  final void Function(String requestId) onOpenChat;

  @override
  State<VolunteerRequestsScreen> createState() =>
      _VolunteerRequestsScreenState();
}

class _VolunteerRequestsScreenState extends State<VolunteerRequestsScreen> {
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
          title: const Text('Session Requests'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Pending'),
              Tab(text: 'Accepted'),
              Tab(text: 'Rejected'),
            ],
          ),
        ),
        body: WorkspaceCanvas(
          tone: WorkspaceTone.requests,
          child: TabBarView(
            children: [
              _RequestList(
                requests: state.requests.requestsByVolunteer(
                  user.uid,
                  status: 'pending',
                ),
                onTap: (r) => _openDetail(r),
                emptyIcon: Icons.hourglass_empty,
                emptyTitle: 'No Pending Requests',
                emptyMessage:
                    'When someone requests your help, it will appear here.',
              ),
              _RequestList(
                requests: state.requests.requestsByVolunteer(
                  user.uid,
                  status: 'accepted',
                ),
                onTap: (r) => _openDetail(r),
                onChat: widget.onOpenChat,
                emptyIcon: Icons.event_available_outlined,
                emptyTitle: 'No Accepted Sessions',
                emptyMessage:
                    'Sessions you accept will be listed here with chat access.',
              ),
              _RequestList(
                requests: state.requests.requestsByVolunteer(
                  user.uid,
                  status: 'rejected',
                ),
                onTap: (r) => _openDetail(r),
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

  void _openDetail(SessionRequest request) {
    Navigator.of(context).pushNamed(
      '/volunteer/request-detail',
      arguments: {'requestId': request.requestId},
    );
  }
}

class _RequestList extends StatelessWidget {
  const _RequestList({
    required this.requests,
    required this.onTap,
    this.onChat,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyMessage,
  });

  final List<SessionRequest> requests;
  final void Function(SessionRequest) onTap;
  final void Function(String requestId)? onChat;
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
        final isPending =
            request.isPending &&
            context.read<AppState>().currentUser?.role == 'volunteer';
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: RequestCard(
            request: request,
            otherName: request.requesterName,
            onTap: () => onTap(request),
            showActions: isPending,
            showChatButton: request.isAccepted && onChat != null,
            onAccept: () => _handleAccept(context, request),
            onReject: () => _handleReject(context, request),
            onChat: () => onChat?.call(request.requestId),
          ),
        );
      },
    );
  }
}

Future<void> _handleAccept(BuildContext context, SessionRequest request) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await context.read<AppState>().requests.accept(request.requestId);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Session Accepted')));
  } catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(e.toString())));
  }
}

Future<void> _handleReject(BuildContext context, SessionRequest request) async {
  final messenger = ScaffoldMessenger.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Reject request?'),
      content: Text(
        'Reject the session request from ${request.requesterName}?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Reject'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  if (!context.mounted) return;
  try {
    await context.read<AppState>().requests.reject(request.requestId);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Request Rejected')));
  } catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(e.toString())));
  }
}
