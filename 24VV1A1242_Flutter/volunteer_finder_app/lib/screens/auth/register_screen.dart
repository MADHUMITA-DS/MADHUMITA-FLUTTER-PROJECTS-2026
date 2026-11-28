import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/design_system.dart';
import '../../state/app_state.dart';
import '../../utils/constants.dart';
import '../../utils/validators.dart';
import '../../widgets/common/app_buttons.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_field.dart';
import '../../widgets/common/app_logo.dart';
import '../../widgets/common/gradient_background.dart';
import '../../widgets/common/animated_reveal.dart';
import '../../widgets/common/user_type_card.dart';
import '../../widgets/common/loading_button.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _locationController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  String _role = AppConstants.roleVolunteer;
  String _avatar = '';
  bool _submitting = false;
  String _error = '';

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _error = '';
    });
    final state = context.read<AppState>();
    try {
      await state.auth.register(
        name: _nameController.text,
        email: _emailController.text,
        phone: _phoneController.text,
        location: _locationController.text,
        role: _role,
        password: _passwordController.text,
        avatar: _avatar,
      );
      if (!mounted) return;
      showAppSnackBar(context, 'Account created successfully!');
      final route = _role == AppConstants.roleVolunteer
          ? '/volunteer/home'
          : '/user/home';
      Navigator.of(context)
        ..popUntil((route) => route.isFirst)
        ..pushReplacementNamed(route);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: AnimatedReveal(
                  child: AppCard(
                    padding: const EdgeInsets.fromLTRB(26, 28, 26, 26),
                    radius: AppRadii.xl,
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Center(child: AppLogo(size: 52, showName: false)),
                          const SizedBox(height: 14),
                          Text(
                            'Create Account',
                            textAlign: TextAlign.center,
                            style: textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Join the community to volunteer or find help.',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'I want to',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Column(
                            children: [
                              UserTypeCard(
                                icon: Icons.handshake_outlined,
                                title: 'Volunteer',
                                subtitle: 'I want to help others',
                                color: AppColors.brand,
                                selected: _role == AppConstants.roleVolunteer,
                                onTap: () => setState(
                                  () => _role = AppConstants.roleVolunteer,
                                ),
                              ),
                              const SizedBox(height: 10),
                              UserTypeCard(
                                icon: Icons.person_search_outlined,
                                title: 'Requester',
                                subtitle: 'I need volunteer help',
                                color: AppColors.secondary,
                                selected: _role == AppConstants.roleRequester,
                                onTap: () => setState(
                                  () => _role = AppConstants.roleRequester,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          AppTextField(
                            controller: _nameController,
                            label: 'Full name',
                            icon: Icons.person_outline_rounded,
                            textCapitalization: TextCapitalization.words,
                            validator: Validators.name,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            controller: _emailController,
                            label: 'Email address',
                            icon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            validator: Validators.email,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            controller: _phoneController,
                            label: 'Phone number',
                            icon: Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                            validator: Validators.phone,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            controller: _locationController,
                            label: 'Location',
                            hint: 'City / area you are based in',
                            icon: Icons.location_on_outlined,
                            textCapitalization: TextCapitalization.words,
                            validator: Validators.location,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            controller: _passwordController,
                            label: 'Password',
                            icon: Icons.lock_outline_rounded,
                            enableObscureToggle: true,
                            validator: Validators.password,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            controller: _confirmController,
                            label: 'Confirm password',
                            icon: Icons.verified_user_outlined,
                            enableObscureToggle: true,
                            validator: (v) => Validators.confirmPassword(
                              v,
                              _passwordController.text,
                            ),
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _register(),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Choose an avatar (optional)',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _AvatarPicker(
                            selected: _avatar,
                            onChanged: (v) => setState(() => _avatar = v),
                          ),
                          if (_error.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.errorContainer.withValues(
                                  alpha: 0.65,
                                ),
                                borderRadius: BorderRadius.circular(AppRadii.md),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.error_outline_rounded,
                                    size: 20,
                                    color: scheme.error,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _error,
                                      style: TextStyle(
                                        color: scheme.error,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 22),
                          PrimaryButton(
                            label: _role == AppConstants.roleVolunteer
                                ? 'Create Volunteer Account'
                                : 'Create Account',
                            icon: Icons.person_add_alt_1_rounded,
                            loading: _submitting,
                            onPressed: _submitting ? null : _register,
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Already have an account?',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              TextButton(
                                onPressed: () => Navigator.of(context).pop(),
                                child: const Text('Login'),
                              ),
                            ],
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

class _AvatarPicker extends StatelessWidget {
  const _AvatarPicker({required this.selected, required this.onChanged});

  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final emoji in AppConstants.avatars)
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => onChanged(emoji),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected == emoji
                    ? scheme.primaryContainer
                    : scheme.surfaceContainerHighest.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(12),
                border: selected == emoji
                    ? Border.all(color: scheme.primary, width: 2)
                    : null,
              ),
              child: Text(emoji, style: const TextStyle(fontSize: 22)),
            ),
          ),
      ],
    );
  }
}