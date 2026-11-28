import 'package:flutter/material.dart';

import '../../app/design_system.dart';
import '../../services/auth_exception.dart';
import '../../services/database_store.dart';
import '../../utils/validators.dart';
import '../../widgets/common/animated_reveal.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_field.dart';
import '../../widgets/common/app_buttons.dart';
import '../../widgets/common/gradient_background.dart';
import '../../widgets/common/loading_button.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _newPasswordController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  Future<void> _reset() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    final store = DatabaseStore.instance;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      final email = _emailController.text.trim().toLowerCase();
      final matching = store.users.values
          .where((u) => u.email.toLowerCase() == email)
          .toList();
      if (matching.isEmpty) {
        throw const AuthException('No account found with this email.');
      }
      store.passwords[matching.first.uid] = _newPasswordController.text;
      if (mounted) {
        showAppSnackBar(
          context,
          'Password has been reset. You can now login.',
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, e.toString(), isError: true);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reset Password'),
        backgroundColor: Colors.transparent,
      ),
      extendBodyBehindAppBar: true,
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: AnimatedReveal(
                  child: AppCard(
                    padding: const EdgeInsets.fromLTRB(28, 30, 28, 26),
                    radius: AppRadii.xl,
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            width: 66,
                            height: 66,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: AppColors.brandGradient,
                              borderRadius: BorderRadius.circular(AppRadii.lg),
                              boxShadow: AppShadows.elevated(
                                context,
                                AppColors.brandDeep,
                              ),
                            ),
                            child: const Icon(
                              Icons.lock_reset_rounded,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Reset Password',
                            textAlign: TextAlign.center,
                            style: textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Enter your account email and choose a new password.',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 24),
                          AppTextField(
                            controller: _emailController,
                            label: 'Account email',
                            icon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            validator: Validators.email,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            controller: _newPasswordController,
                            label: 'New password',
                            icon: Icons.lock_outline_rounded,
                            enableObscureToggle: true,
                            validator: Validators.password,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _reset(),
                          ),
                          const SizedBox(height: 24),
                          PrimaryButton(
                            label: 'Reset Password',
                            icon: Icons.check_circle_outline_rounded,
                            loading: _submitting,
                            onPressed: _submitting ? null : _reset,
                          ),
                          const SizedBox(height: 14),
                          Center(
                            child: TextButton.icon(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.arrow_back_rounded, size: 18),
                              label: const Text('Back to Login'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}