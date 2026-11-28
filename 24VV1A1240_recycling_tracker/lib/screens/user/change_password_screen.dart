import 'package:flutter/material.dart';

import '../../services/app_scope.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/custom_text_field.dart';

/// Dummy change password screen: the current password is checked against the
/// local account and the new password is stored in memory.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscure = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    final error = AppScope.read(context).changePassword(
      currentPassword: _currentController.text,
      newPassword: _newController.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error != null) {
      AppSnack.error(context, error);
      return;
    }

    AppSnack.success(context, 'Password changed successfully.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Change Password')),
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
                    const Text(
                      'Choose a new password',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF17251A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Use at least 6 characters.',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFF6B7B6E),
                      ),
                    ),
                    const SizedBox(height: 20),
                    CustomTextField(
                      controller: _currentController,
                      labelText: 'Current password',
                      prefixIcon: Icons.lock_outline,
                      obscureText: _obscure,
                      validator: (value) => (value?.isEmpty ?? true)
                          ? 'Please enter your current password'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _newController,
                      labelText: 'New password',
                      prefixIcon: Icons.lock_reset_outlined,
                      obscureText: _obscure,
                      validator: (value) {
                        final password = value ?? '';
                        if (password.isEmpty) return 'Please enter a password';
                        if (password.length < 6) {
                          return 'Password must be at least 6 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _confirmController,
                      labelText: 'Confirm new password',
                      prefixIcon: Icons.lock_reset_outlined,
                      obscureText: _obscure,
                      validator: (value) {
                        if ((value ?? '').isEmpty) {
                          return 'Please confirm your new password';
                        }
                        if (value != _newController.text) {
                          return 'Passwords do not match';
                        }
                        return null;
                      },
                      suffixIcon: IconButton(
                        tooltip: _obscure ? 'Show password' : 'Hide password',
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    PrimaryButton(
                      label: 'Update Password',
                      icon: Icons.lock_reset,
                      isLoading: _isLoading,
                      onPressed: _changePassword,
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
