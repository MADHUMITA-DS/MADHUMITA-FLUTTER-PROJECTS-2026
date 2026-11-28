import 'package:flutter/material.dart';

import 'database_service.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, this.onLogout});
  final VoidCallback? onLogout;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String _name = 'Alex Morgan';
  String _email = 'alex.morgan@email.com';
  String _phone = '+1 555 014 8820';
  String _location = 'Brooklyn, New York';

  Future<void> _editProfile() async {
    final name = TextEditingController(text: _name);
    final email = TextEditingController(text: _email);
    final phone = TextEditingController(text: _phone);
    final location = TextEditingController(text: _location);
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          22,
          8,
          22,
          24 + MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Edit profile',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 18),
              TextField(
                controller: name,
                decoration: const InputDecoration(
                  labelText: 'Full name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email address',
                  prefixIcon: Icon(Icons.mail_outline),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone number',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: location,
                decoration: const InputDecoration(
                  labelText: 'Default location',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async {
                    if (name.text.trim().isEmpty || email.text.trim().isEmpty) {
                      ScaffoldMessenger.of(sheetContext).showSnackBar(
                        const SnackBar(
                          content: Text('Name and email are required.'),
                        ),
                      );
                      return;
                    }
                    await DatabaseService.instance.updateUser(
                      email: email.text.trim(),
                      name: name.text.trim(),
                      phone: phone.text.trim(),
                      location: location.text.trim(),
                    );
                    if (!sheetContext.mounted) return;
                    Navigator.pop(sheetContext, true);
                  },
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Save profile'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final updatedName = name.text;
    final updatedEmail = email.text;
    final updatedPhone = phone.text;
    final updatedLocation = location.text;
    name.dispose();
    email.dispose();
    phone.dispose();
    location.dispose();
    if (saved == true && mounted) {
      setState(() {
        _name = updatedName;
        _email = updatedEmail;
        _phone = updatedPhone;
        _location = updatedLocation;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Profile',
                style: Theme.of(context).textTheme.displaySmall,
              ),
            ),
            IconButton(
              onPressed: _editProfile,
              tooltip: 'Edit profile',
              icon: const Icon(Icons.edit_outlined),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF173B3D),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 30,
                backgroundColor: Color(0xFFD8F3ED),
                child: Icon(Icons.person, color: Color(0xFF0C8F86), size: 31),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _email,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .7),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _editProfile,
                color: Colors.white,
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(
                  Icons.phone_outlined,
                  color: Color(0xFF0C8F86),
                ),
                title: const Text('Phone'),
                subtitle: Text(_phone),
              ),
              ListTile(
                leading: const Icon(
                  Icons.location_on_outlined,
                  color: Color(0xFF0C8F86),
                ),
                title: const Text('Default location'),
                subtitle: Text(_location),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...[
          (
            Icons.receipt_long_outlined,
            'My bookings',
            'View upcoming and past services',
          ),
          (
            Icons.credit_card_outlined,
            'Payment methods',
            'Cards and payment preferences',
          ),
          (Icons.help_outline, 'Help center', 'We are here when you need us'),
          (Icons.logout_outlined, 'Log out', 'Choose a different account role'),
        ].map(
          (item) => ListTile(
            onTap: item.$2 == 'Log out' ? widget.onLogout : null,
            contentPadding: const EdgeInsets.symmetric(vertical: 5),
            leading: CircleAvatar(
              backgroundColor: const Color(0xFFE4F4EF),
              child: Icon(item.$1, color: const Color(0xFF0C8F86), size: 20),
            ),
            title: Text(
              item.$2,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(item.$3),
            trailing: const Icon(Icons.chevron_right, color: Color(0xFF9AA5A3)),
          ),
        ),
      ],
    );
  }
}
