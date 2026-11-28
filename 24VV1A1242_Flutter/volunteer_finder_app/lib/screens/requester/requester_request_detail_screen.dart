import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/session_request.dart';
import '../../state/app_state.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/status_badge.dart';

class RequesterRequestDetailScreen extends StatelessWidget {
  const RequesterRequestDetailScreen({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final request = state.requests.get(requestId);
    if (request == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Request')),
        body: const EmptyState(
          icon: Icons.search_off,
          title: 'Request Not Found',
          message: 'This request may have been removed.',
        ),
      );
    }
    return _Detail(request: request);
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.request});

  final SessionRequest request;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final state = context.read<AppState>();
    final chatId = state.requests.chatForRequest(request.requestId)?.chatId;

    return Scaffold(
      appBar: AppBar(title: Text(request.purpose)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              request.volunteerName,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              request.requiredSkill,
                              style: TextStyle(
                                color: scheme.primary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(status: request.status),
                    ],
                  ),
                  const Divider(height: 28),
                  _Row(
                    icon: Icons.edit_note,
                    label: 'Purpose',
                    value: request.purpose,
                  ),
                  _Row(
                    icon: Icons.calendar_today_outlined,
                    label: 'Date',
                    value: Helpers.formatDate(request.date),
                  ),
                  _Row(
                    icon: Icons.schedule,
                    label: 'Time',
                    value: '${request.startTime} – ${request.endTime}',
                  ),
                  _Row(
                    icon: Icons.location_on_outlined,
                    label: 'Location',
                    value: request.location,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your Message',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Text(request.message, style: const TextStyle(height: 1.4)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (request.isAccepted) ...[
            if (chatId != null)
              FilledButton.tonalIcon(
                onPressed: () =>
                    Navigator.of(context).pushNamed('/chat', arguments: chatId),
                icon: const Icon(Icons.chat_bubble_outline),
                label: const Text('Open Chat'),
              ),
            const SizedBox(height: 8),
            Text(
              'Your session was accepted. You can now communicate with ${request.volunteerName}.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
            ),
          ] else if (request.isPending) ...[
            Card(
              color: const Color(0xFFFEF3C7),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.hourglass_top,
                        color: Color(0xFFB45309)),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Waiting for Volunteer Response',
                        style: TextStyle(
                          color: Color(0xFFB45309),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else if (request.isRejected) ...[
            Card(
              color: scheme.errorContainer.withValues(alpha: 0.3),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.cancel, color: scheme.error),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Request Rejected',
                        style: TextStyle(
                          color: scheme.onErrorContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (request.isAccepted) ...[
            const SizedBox(height: 16),
            Center(
              child: Text(
                'Status: Accepted',
                style: TextStyle(
                  color: const Color(0xFF15803D),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: scheme.primary),
          const SizedBox(width: 12),
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}