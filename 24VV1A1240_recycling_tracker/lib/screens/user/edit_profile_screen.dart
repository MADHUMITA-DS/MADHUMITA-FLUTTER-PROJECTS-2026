import 'package:flutter/material.dart';

import '../../services/app_scope.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/custom_text_field.dart';

/// Lets the user change name, phone number, address and area.
/// The changes are kept in memory (and on the device for saved accounts).
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;

  String? _area;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final user = AppScope.read(context).activeUser;
    _nameController = TextEditingController(text: user.fullName);
    _phoneController = TextEditingController(text: user.phone);
    _addressController = TextEditingController(text: user.address);
    _area = user.area;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_area == null) {
      AppSnack.error(context, 'Please select your area.');
      return;
    }

    setState(() => _isLoading = true);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    AppScope.read(context).updateProfile(
      fullName: _nameController.text,
      phone: _phoneController.text,
      address: _addressController.text,
      area: _area!,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    AppSnack.success(context, 'Profile updated successfully.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final areaNames = AppScope.watch(context).areaNames;

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CustomTextField(
                      controller: _nameController,
                      labelText: 'Full Name',
                      prefixIcon: Icons.person_outline,
                      validator: (value) => (value?.trim().isEmpty ?? true)
                          ? 'Please enter your full name'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _phoneController,
                      labelText: 'Phone Number',
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      validator: (value) => (value?.trim().length ?? 0) < 10
                          ? 'Enter a valid 10 digit phone number'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _area,
                      decoration: const InputDecoration(
                        labelText: 'Area',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                      items: [
                        for (final name in areaNames)
                          DropdownMenuItem(value: name, child: Text(name)),
                      ],
                      onChanged: (value) => setState(() => _area = value),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _addressController,
                      labelText: 'House Address',
                      prefixIcon: Icons.home_outlined,
                      maxLines: 2,
                      minLines: 1,
                      validator: (value) => (value?.trim().isEmpty ?? true)
                          ? 'Please enter your house address'
                          : null,
                    ),
                    const SizedBox(height: 24),
                    PrimaryButton(
                      label: 'Save Changes',
                      icon: Icons.save_outlined,
                      isLoading: _isLoading,
                      onPressed: _save,
                    ),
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
