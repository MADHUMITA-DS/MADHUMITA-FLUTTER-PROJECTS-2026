import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/design_system.dart';
import '../../models/volunteer_profile.dart';
import '../../state/app_state.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/app_avatar.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/dashboard_section.dart';
import '../../widgets/common/loading_button.dart';

class RequestSessionScreen extends StatefulWidget {
  const RequestSessionScreen({super.key, required this.volunteerId});

  final String volunteerId;

  @override
  State<RequestSessionScreen> createState() => _RequestSessionScreenState();
}

class _RequestSessionScreenState extends State<RequestSessionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _purposeController = TextEditingController();
  final _locationController = TextEditingController();
  final _messageController = TextEditingController();
  final _extraController = TextEditingController();

  VolunteerProfile? _volunteer;
  String? _requiredSkill;
  DateTime? _date;
  TimeOfDay _startTime = const TimeOfDay(hour: 10, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 12, minute: 0);
  bool _sending = false;
  bool _messageEdited = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _volunteer ??=
        context.read<AppState>().volunteerById(widget.volunteerId);
  }

  @override
  void dispose() {
    _purposeController.dispose();
    _locationController.dispose();
    _messageController.dispose();
    _extraController.dispose();
    super.dispose();
  }

  String _generateMessage() {
    final vol = _volunteer;
    if (vol == null) return '';
    final purpose = _purposeController.text.trim();
    final date = _date == null ? '[Date]' : Helpers.formatDate(_date!);
    final start = Helpers.formatTime(_startTime);
    final end = Helpers.formatTime(_endTime);
    final location = _locationController.text.trim();
    final extra = _extraController.text.trim();

    var message =
        'Hi ${vol.name},\n\n'
        'I would like to request your help for a '
        '${purpose.isEmpty ? '[Purpose]' : purpose} session on $date '
        'from $start to $end at ${location.isEmpty ? '[Location]' : location}.\n\n'
        'I would appreciate your support for this session.\n\n'
        'Please let me know if you are available.\n\n'
        'Thank you.';
    if (extra.isNotEmpty) {
      message += '\n\n$extra';
    }
    return message;
  }

  void _regenerate() {
    setState(() {
      _messageController.text = _generateMessage();
      _messageEdited = false;
    });
  }

  void _onFieldChanged() {
    if (!_messageEdited) {
      _messageController.text = _generateMessage();
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      helpText: 'Select session date',
    );
    if (picked != null) {
      setState(() => _date = picked);
      _onFieldChanged();
    }
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startTime = picked;
      } else {
        _endTime = picked;
      }
    });
    _onFieldChanged();
  }

  Future<void> _send(AppState state) async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final requester = state.currentUser;
    final vol = _volunteer;
    if (requester == null || vol == null) return;
    if (_endTime.hour * 60 + _endTime.minute <=
        _startTime.hour * 60 + _startTime.minute) {
      showAppSnackBar(
        context,
        'End time must be after start time.',
        isError: true,
      );
      return;
    }

    setState(() => _sending = true);
    try {
      await state.requests.create(
        requester: requester,
        volunteerId: widget.volunteerId,
        purpose: _purposeController.text,
        requiredSkill: _requiredSkill ?? 'General Help',
        date: _date!,
        startTime: Helpers.formatTime(_startTime),
        endTime: Helpers.formatTime(_endTime),
        location: _locationController.text,
        message: _messageController.text,
      );
      if (!mounted) return;
      showAppSnackBar(context, 'Request sent to ${vol.name}!');
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil('/user/home', (route) => route.isFirst);
    } catch (e) {
      if (mounted) showAppSnackBar(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final state = context.watch<AppState>();
    final vol = _volunteer;
    if (vol == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Request Session')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final skillOptions = {
      ...vol.skills,
      if ((_requiredSkill ?? '').isNotEmpty) _requiredSkill!,
    }.toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Request Session')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _VolunteerHeader(vol: vol),
                    const SizedBox(height: 18),
                    const DashboardSection('About the help'),
                    const SizedBox(height: 10),
                    AppCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DropdownButtonFormField<String>(
                            initialValue: _requiredSkill,
                            decoration: const InputDecoration(
                              labelText: 'Required skill',
                              prefixIcon: Icon(Icons.workspace_premium_outlined),
                            ),
                            hint: const Text('Select a skill'),
                            items: [
                              for (final skill in skillOptions)
                                DropdownMenuItem(
                                  value: skill,
                                  child: Text(skill),
                                ),
                            ],
                            onChanged: (value) => setState(() {
                              _requiredSkill = value;
                            }),
                            validator: (v) =>
                                v == null ? 'Required skill is required' : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _purposeController,
                            decoration: const InputDecoration(
                              labelText: 'Session purpose',
                              hintText:
                                  'e.g. Teach basic computer skills to students',
                              prefixIcon: Icon(Icons.edit_note_rounded),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Purpose is required'
                                : null,
                            onChanged: (_) => setState(_onFieldChanged),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const DashboardSection('When & where'),
                    const SizedBox(height: 10),
                    AppCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _PickerField(
                                  label: 'Date',
                                  icon: Icons.calendar_today_outlined,
                                  value: _date == null
                                      ? 'Select date'
                                      : Helpers.formatDate(_date!),
                                  onTap: _pickDate,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _PickerField(
                                  label: 'Start time',
                                  icon: Icons.schedule_rounded,
                                  value: Helpers.formatTime(_startTime),
                                  onTap: () => _pickTime(isStart: true),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _PickerField(
                                  label: 'End time',
                                  icon: Icons.schedule_rounded,
                                  value: Helpers.formatTime(_endTime),
                                  onTap: () => _pickTime(isStart: false),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _PickerField(
                                  label: 'Volunteer location',
                                  icon: Icons.location_on_outlined,
                                  value: '',
                                  showValue: false,
                                  onTap: null,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _locationController,
                            decoration: const InputDecoration(
                              labelText: 'Session location',
                              hintText: 'e.g. Community Center',
                              prefixIcon: Icon(Icons.location_on_outlined),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Location is required'
                                : null,
                            onChanged: (_) => setState(_onFieldChanged),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const DashboardSection('Your message'),
                    const SizedBox(height: 10),
                    AppCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _extraController,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Additional message (optional)',
                              hintText: 'Anything else the volunteer should know',
                              prefixIcon: Icon(Icons.notes_rounded),
                              alignLabelWithHint: true,
                            ),
                            onChanged: (_) => setState(_onFieldChanged),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Request message',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _regenerate,
                                icon: const Icon(Icons.refresh_rounded, size: 18),
                                label: const Text('Regenerate'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          TextFormField(
                            controller: _messageController,
                            maxLines: 8,
                            decoration: InputDecoration(
                              hintText: 'Generated message will appear here',
                              alignLabelWithHint: true,
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Message cannot be empty'
                                : null,
                            onChanged: (_) {
                              if (!_messageEdited) {
                                setState(() => _messageEdited = true);
                              }
                            },
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'You can edit this message before sending.',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    LoadingButton(
                      label: 'Send Request',
                      icon: Icons.send_outlined,
                      loading: _sending,
                      onPressed: () => _send(state),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VolunteerHeader extends StatelessWidget {
  const _VolunteerHeader({required this.vol});

  final VolunteerProfile vol;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          AppAvatar(name: vol.name, avatar: vol.avatar, radius: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Requesting help from',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                Text(
                  vol.name,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.brandMist,
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.volunteer_activism, size: 15, color: AppColors.brand),
                SizedBox(width: 4),
                Text(
                  'Volunteer',
                  style: TextStyle(
                    color: AppColors.brandDeep,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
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

class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.icon,
    required this.value,
    this.onTap,
    this.showValue = true,
  });

  final String label;
  final IconData icon;
  final String value;
  final VoidCallback? onTap;
  final bool showValue;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = onTap == null ? scheme.onSurfaceVariant : scheme.primary;
    return Material(
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Icon(icon, size: 18, color: color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      showValue ? value : '',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: onTap == null
                            ? scheme.onSurfaceVariant
                            : scheme.onSurface,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}