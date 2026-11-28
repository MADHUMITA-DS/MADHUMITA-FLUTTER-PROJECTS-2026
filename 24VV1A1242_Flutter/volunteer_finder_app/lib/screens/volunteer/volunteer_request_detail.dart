import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/session_request.dart';
import '../../state/app_state.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/loading_button.dart';

class VolunteerRequestDetailScreen extends StatefulWidget {
  const VolunteerRequestDetailScreen({super.key, required this.requestId});

  final String requestId;

  @override
  State<VolunteerRequestDetailScreen> createState() =>
      _VolunteerRequestDetailScreenState();
}

class _VolunteerRequestDetailScreenState
    extends State<VolunteerRequestDetailScreen> {
  bool _processing = false;

  Future<void> _accept() async {
    setState(() => _processing = true);
    try {
      await context.read<AppState>().requests.accept(widget.requestId);
      if (mounted) {
        showAppSnackBar(context, 'Session Accepted! Chat is now available.');
      }
    } catch (e) {
      if (mounted) showAppSnackBar(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _reject() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject request?'),
        content: const Text('Reject this session request?'),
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
    if (!mounted) return;
    setState(() => _processing = true);
    try {
      await context.read<AppState>().requests.reject(widget.requestId);
      if (mounted) {
        showAppSnackBar(context, 'Request Rejected');
      }
    } catch (e) {
      if (mounted) showAppSnackBar(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _complete() async {
    setState(() => _processing = true);
    try {
      await context.read<AppState>().requests.markCompleted(widget.requestId);
      if (mounted) showAppSnackBar(context, 'Session marked as completed.');
    } catch (e) {
      if (mounted) showAppSnackBar(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final request = state.requests.get(widget.requestId);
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
    return _buildDetail(context, state, request);
  }

  Widget _buildDetail(
    BuildContext context,
    AppState state,
    SessionRequest request,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final requester = state.users.getUser(request.requesterId);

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
                      if (requester != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: Icon(
                            Icons.account_circle_outlined,
                            size: 44,
                            color: scheme.primary,
                          ),
                        ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              request.requesterName,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            if (requester != null)
                              Text(
                                requester.email,
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 13,
                                ),
                              ),
                          ],
                        ),
                      ),
                      _StatusPill(status: request.status),
                    ],
                  ),
                  const Divider(height: 28),
                  _DetailRow(
                    icon: Icons.edit_note,
                    label: 'Purpose',
                    value: request.purpose,
                  ),
                  _DetailRow(
                    icon: Icons.workspace_premium_outlined,
                    label: 'Required Skill',
                    value: request.requiredSkill,
                  ),
                  _DetailRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Date',
                    value: Helpers.formatDate(request.date),
                  ),
                  _DetailRow(
                    icon: Icons.schedule,
                    label: 'Time',
                    value: '${request.startTime} – ${request.endTime}',
                  ),
                  _DetailRow(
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
                    'Request Message',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest.withValues(
                        alpha: 0.5,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: scheme.outlineVariant.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      request.message,
                      style: TextStyle(color: scheme.onSurface, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (request.isPending) ...[
            Row(
              children: [
                Expanded(
                  child: LoadingButton(
                    label: 'Reject',
                    icon: Icons.close,
                    isOutlined: true,
                    loading: _processing,
                    onPressed: _reject,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: LoadingButton(
                    label: 'Accept',
                    icon: Icons.check,
                    loading: _processing,
                    onPressed: _accept,
                  ),
                ),
              ],
            ),
          ] else if (request.isAccepted) ...[
            if (chatId != null)
              FilledButton.tonalIcon(
                onPressed: () =>
                    Navigator.of(context).pushNamed('/chat', arguments: chatId),
                icon: const Icon(Icons.chat_bubble_outline),
                label: const Text('Open Chat'),
              )
            else
              const SizedBox.shrink(),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _processing ? null : _complete,
              icon: const Icon(Icons.task_alt, size: 20),
              label: const Text('Mark Session Completed'),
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
                        'This request was rejected.',
                        style: TextStyle(
                          color: scheme.onErrorContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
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
        children: [
          Icon(icon, size: 20, color: scheme.primary),
          const SizedBox(width: 12),
          SizedBox(
            width: 110,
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

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'accepted' => const Color(0xFF16A34A),
      'rejected' => const Color(0xFFDC2626),
      'completed' => const Color(0xFF2563EB),
      _ => const Color(0xFFD97706),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status[0].toUpperCase() + status.substring(1),
        style: TextStyle(
          color: color,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
