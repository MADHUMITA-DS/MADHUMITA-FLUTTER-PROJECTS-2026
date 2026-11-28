import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/user.dart';
import '../services/session_controller.dart';
import '../theme/app_colors.dart';

class EditProfileScreen extends StatefulWidget {
  final LocalUser user;
  const EditProfileScreen({super.key, required this.user});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final formKey = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.user.name);
  late final email = TextEditingController(text: widget.user.email);
  late final phone = TextEditingController(text: widget.user.phone);
  bool saving = false;
  @override
  void dispose() {
    name.dispose();
    email.dispose();
    phone.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      final updated = LocalUser(
        id: widget.user.id,
        name: name.text.trim(),
        email: email.text.trim(),
        phone: phone.text.trim(),
      );
      await DatabaseHelper.instance.updateCurrentUser(updated);
      SessionController.instance.signIn(
        email: updated.email,
        userId: updated.id,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() => saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Bad state: ', '')),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => FormScreen(
    title: 'Edit Profile',
    formKey: formKey,
    saving: saving,
    onSave: save,
    fields: [
      TextFormField(
        controller: name,
        validator: required,
        decoration: const InputDecoration(labelText: 'Name'),
      ),
      TextFormField(
        controller: email,
        validator: validEmail,
        decoration: const InputDecoration(labelText: 'Email'),
      ),
      TextFormField(
        controller: phone,
        validator: required,
        decoration: const InputDecoration(labelText: 'Phone number'),
      ),
    ],
  );
}

String? required(String? value) =>
    value == null || value.trim().isEmpty ? 'Required' : null;
String? validEmail(String? value) =>
    value == null ||
        !RegExp(
          r"^[A-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Z0-9](?:[A-Z0-9-]{0,61}[A-Z0-9])?(?:\.[A-Z0-9](?:[A-Z0-9-]{0,61}[A-Z0-9])?)+$",
          caseSensitive: false,
        ).hasMatch(value.trim())
    ? 'Enter a valid email'
    : null;

class VehicleScreen extends StatefulWidget {
  const VehicleScreen({super.key});
  @override
  State<VehicleScreen> createState() => _VehicleScreenState();
}

class _VehicleScreenState extends State<VehicleScreen> {
  final formKey = GlobalKey<FormState>();
  final type = TextEditingController();
  final model = TextEditingController();
  final color = TextEditingController();
  final registration = TextEditingController();
  bool loading = true;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final value = await DatabaseHelper.instance.getVehicle();
    if (!mounted) return;
    if (value != null) {
      type.text = value['type'] as String;
      model.text = value['model'] as String;
      color.text = value['color'] as String;
      registration.text = value['registration'] as String;
    }
    setState(() => loading = false);
  }

  @override
  void dispose() {
    type.dispose();
    model.dispose();
    color.dispose();
    registration.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    await DatabaseHelper.instance.saveVehicle({
      'type': type.text.trim(),
      'model': model.text.trim(),
      'color': color.text.trim(),
      'registration': registration.text.trim(),
    });
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> remove() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete vehicle?'),
        content: const Text('Remove your saved vehicle?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) await DatabaseHelper.instance.deleteVehicle();
    if (confirmed == true && mounted) {
      type.clear();
      model.clear();
      color.clear();
      registration.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('My Vehicle')),
      body: FormScreen(
        formKey: formKey,
        title: 'My Vehicle',
        saving: false,
        onSave: save,
        fields: [
          TextFormField(
            controller: type,
            validator: required,
            decoration: const InputDecoration(labelText: 'Vehicle type'),
          ),
          TextFormField(
            controller: model,
            validator: required,
            decoration: const InputDecoration(labelText: 'Model'),
          ),
          TextFormField(
            controller: color,
            validator: required,
            decoration: const InputDecoration(labelText: 'Color'),
          ),
          TextFormField(
            controller: registration,
            validator: required,
            decoration: const InputDecoration(labelText: 'Registration number'),
          ),
          OutlinedButton(
            onPressed: remove,
            child: const Text('Delete Vehicle'),
          ),
        ],
      ),
    );
  }
}

class PaymentMethodsScreen extends StatefulWidget {
  const PaymentMethodsScreen({super.key});
  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  String? method;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    method = await DatabaseHelper.instance.getPaymentMethod();
    if (mounted) setState(() {});
  }

  Future<void> choose() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: ['UPI', 'Cash', 'Other']
              .map(
                (item) => ListTile(
                  title: Text(item),
                  onTap: () => Navigator.pop(sheetContext, item),
                ),
              )
              .toList(),
        ),
      ),
    );
    if (selected == null) return;
    await DatabaseHelper.instance.savePaymentMethod(selected);
    if (mounted) setState(() => method = selected);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Payment Methods')),
    body: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            method == null
                ? 'No preferred method selected.'
                : 'Preferred payment method: $method',
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: choose,
            icon: const Icon(Icons.add),
            label: Text(
              method == null ? 'Add Payment Method' : 'Change Payment Method',
            ),
          ),
          const SizedBox(height: 12),
          const Text('This local preference does not process payments.'),
        ],
      ),
    ),
  );
}

class NotificationPreferencesScreen extends StatefulWidget {
  const NotificationPreferencesScreen({super.key});
  @override
  State<NotificationPreferencesScreen> createState() =>
      _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState
    extends State<NotificationPreferencesScreen> {
  Map<String, bool> values = {};
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    values = await DatabaseHelper.instance.getNotificationPreferences();
    if (mounted) setState(() {});
  }

  Future<void> toggle(String key, bool value) async {
    setState(() => values[key] = value);
    await DatabaseHelper.instance.saveNotificationPreferences(values);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _tile('Booking confirmations', 'confirmations'),
          _tile('Booking cancellations', 'cancellations'),
          _tile('Ride reminders', 'reminders'),
          _tile('General notifications', 'general'),
        ],
      ),
    );
  }

  Widget _tile(String title, String key) => SwitchListTile(
    title: Text(title),
    value: values[key] ?? true,
    onChanged: (value) => toggle(key, value),
  );
}

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  int _historyVersion = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.lavender,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.support_agent_rounded,
                  color: AppColors.ink,
                  size: 28,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Find quick answers or save a support request for later.',
                    style: TextStyle(color: AppColors.textDark, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _Faq(
            'How do I find a ride?',
            'Choose pickup and drop-off locations on Find Rides, then search.',
          ),
          _Faq(
            'How do I post a ride?',
            'Use the + button on Find Rides and save the ride details.',
          ),
          _Faq(
            'How do I book a seat?',
            'Open a ride, choose seats, and confirm the local booking.',
          ),
          _Faq(
            'How are seats updated?',
            'Booking decreases available seats; cancellation restores them.',
          ),
          _Faq(
            'How do I edit my profile?',
            'Open Profile, choose Edit Profile, and save your details.',
          ),
          SizedBox(height: 18),
          const Text(
            'Contact Support',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Send a support request and keep it saved on this device.',
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () async {
              final submitted = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => const SupportRequestScreen()),
              );
              if (submitted == true && mounted) {
                setState(() => _historyVersion++);
              }
            },
            icon: const Icon(Icons.mail_outline_rounded),
            label: const Text('Contact Support'),
          ),
          const SizedBox(height: 20),
          const Text(
            'Previous requests',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          SupportRequestHistory(key: ValueKey(_historyVersion)),
        ],
      ),
    );
  }
}

class SupportRequestScreen extends StatefulWidget {
  const SupportRequestScreen({super.key});

  @override
  State<SupportRequestScreen> createState() => _SupportRequestScreenState();
}

class _SupportRequestScreenState extends State<SupportRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _message = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    await DatabaseHelper.instance.createSupportRequest(
      subject: _subject.text,
      message: _message.text,
    );
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Contact Support')),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextFormField(
            controller: _subject,
            validator: required,
            decoration: const InputDecoration(labelText: 'Subject'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _message,
            minLines: 5,
            maxLines: 8,
            validator: required,
            decoration: const InputDecoration(labelText: 'How can we help?'),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _saving ? null : _submit,
            child: Text(_saving ? 'Sending...' : 'Save Support Request'),
          ),
        ],
      ),
    ),
  );
}

class SupportRequestHistory extends StatefulWidget {
  const SupportRequestHistory({super.key});

  @override
  State<SupportRequestHistory> createState() => _SupportRequestHistoryState();
}

class _SupportRequestHistoryState extends State<SupportRequestHistory> {
  late Future<List<Map<String, Object?>>> _requests;

  @override
  void initState() {
    super.initState();
    _requests = DatabaseHelper.instance.getSupportRequests();
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, Object?>>>(
        future: _requests,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.data!.isEmpty) {
            return const Text(
              'No support requests yet.',
              style: TextStyle(color: Colors.grey),
            );
          }
          return Column(
            children: snapshot.data!
                .map(
                  (request) => ExpansionTile(
                    title: Text(request['subject'] as String),
                    subtitle: Text(
                      (request['created_at'] as String).split('T').first,
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(request['message'] as String),
                        ),
                      ),
                    ],
                  ),
                )
                .toList(),
          );
        },
      );
}

class _Faq extends StatelessWidget {
  final String title;
  final String answer;
  const _Faq(this.title, this.answer);
  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: Text(title),
    children: [Padding(padding: const EdgeInsets.all(16), child: Text(answer))],
  );
}

class FormScreen extends StatelessWidget {
  final String title;
  final GlobalKey<FormState> formKey;
  final List<Widget> fields;
  final bool saving;
  final VoidCallback onSave;
  const FormScreen({
    super.key,
    required this.title,
    required this.formKey,
    required this.fields,
    required this.saving,
    required this.onSave,
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: Form(
      key: formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ...fields.map(
            (field) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: field,
            ),
          ),
          ElevatedButton(
            onPressed: saving ? null : onSave,
            child: Text(saving ? 'Saving...' : 'Save'),
          ),
        ],
      ),
    ),
  );
}
