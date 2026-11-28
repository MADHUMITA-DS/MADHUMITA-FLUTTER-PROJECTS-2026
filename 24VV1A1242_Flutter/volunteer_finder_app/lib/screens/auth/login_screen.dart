import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/design_system.dart';
import '../../state/app_state.dart';
import '../../utils/constants.dart';
import '../../utils/validators.dart';
import '../../widgets/common/animated_reveal.dart';
import '../../widgets/common/app_buttons.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_field.dart';
import '../../widgets/common/app_logo.dart';
import '../../widgets/common/gradient_background.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;
  bool _submitting = false;
  String _error = '';

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login(AppState state, {String? email, String? password}) async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = '';
    });
    try {
      await state.login(
        email: email ?? _emailController.text,
        password: password ?? _passwordController.text,
      );
      if (!mounted) return;
      final role = state.currentUser?.role == 'volunteer'
          ? '/volunteer/home'
          : '/user/home';
      Navigator.of(context)
        ..popUntil((route) => route.isFirst)
        ..pushReplacementNamed(role);
    } catch (e) {
      if (!mounted) return;
      String msg = e.toString();
      if (msg.startsWith('Instance of')) {
        msg = 'Login failed. Please check your credentials.';
      }
      setState(() => _error = msg.replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _demoLogin(String role) async {
    final state = context.read<AppState>();
    await _login(
      state,
      email: role == 'volunteer' ? 'vol@demo.com' : 'user@demo.com',
      password: 'demo1234',
    );
  }

  void _goRegister() {
    Navigator.of(context).pushNamed('/register');
  }

  void _goForgot() {
    Navigator.of(context).pushNamed('/forgot-password');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 960;
            if (!wide) return _mobileLayout();
            return Row(
              children: [
                const Expanded(flex: 5, child: _BrandPanel()),
                Expanded(
                  flex: 6,
                  child: _FormArea(
                    formKey: _formKey,
                    emailController: _emailController,
                    passwordController: _passwordController,
                    obscure: _obscure,
                    submitting: _submitting,
                    error: _error,
                    onToggleObscure: () => setState(() => _obscure = !_obscure),
                    onSubmit: () => Validators.validate(
                      _formKey,
                      () => _login(context.read<AppState>()),
                    ),
                    onDemoVolunteer: _submitting
                        ? null
                        : () => _demoLogin('volunteer'),
                    onDemoRequester: _submitting
                        ? null
                        : () => _demoLogin('requester'),
                    onForgot: _submitting ? null : _goForgot,
                    onRegister: _submitting ? null : _goRegister,
                    headerVisible: true,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _mobileLayout() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedReveal(child: const Center(child: AppLogo(size: 44))),
            const SizedBox(height: 26),
            AnimatedReveal(
              delay: const Duration(milliseconds: 90),
              child: _MobileHero(),
            ),
            const SizedBox(height: 20),
            AnimatedReveal(
              delay: const Duration(milliseconds: 160),
              child: _FormArea(
                formKey: _formKey,
                emailController: _emailController,
                passwordController: _passwordController,
                obscure: _obscure,
                submitting: _submitting,
                error: _error,
                onToggleObscure: () => setState(() => _obscure = !_obscure),
                onSubmit: () => Validators.validate(
                  _formKey,
                  () => _login(context.read<AppState>()),
                ),
                onDemoVolunteer: _submitting
                    ? null
                    : () => _demoLogin('volunteer'),
                onDemoRequester: _submitting
                    ? null
                    : () => _demoLogin('requester'),
                onForgot: _submitting ? null : _goForgot,
                onRegister: _submitting ? null : _goRegister,
                headerVisible: false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Left-side branding + illustration panel shown on wide screens.
class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  static const _features = [
    (Icons.volunteer_activism, 'Helping'),
    (Icons.groups_rounded, 'Community'),
    (Icons.diversity_3_rounded, 'People'),
    (Icons.favorite_rounded, 'Connection'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.heroGradient,
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(48, 36, 48, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppLogo(light: true, size: 42),
              const Spacer(),
              AnimatedReveal(
                delay: const Duration(milliseconds: 80),
                child: Text(
                  'Make a Difference.\nConnect. Volunteer.',
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        height: 1.16,
                        letterSpacing: -0.6,
                      ),
                ),
              ),
              const SizedBox(height: 18),
              AnimatedReveal(
                delay: const Duration(milliseconds: 160),
                child: Text(
                  'Connect with people who need help and make a meaningful '
                  'difference in your community.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.white.withValues(alpha: 0.92),
                        height: 1.55,
                      ),
                ),
              ),
              const SizedBox(height: 34),
              AnimatedReveal(
                delay: const Duration(milliseconds: 240),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final (icon, label) in _features)
                      _GlassFeature(icon: icon, label: label),
                  ],
                ),
              ),
              const Spacer(),
              AnimatedReveal(
                delay: const Duration(milliseconds: 300),
                child: Row(
                  children: [
                    const _AvatarBubble(label: '🤝'),
                    Transform.translate(
                      offset: const Offset(-6, 0),
                      child: const _AvatarBubble(label: '🙏'),
                    ),
                    Transform.translate(
                      offset: const Offset(-12, 0),
                      child: const _AvatarBubble(label: '❤️'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Join a growing community that turns goodwill into action.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12.5,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassFeature extends StatelessWidget {
  const _GlassFeature({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarBubble extends StatelessWidget {
  const _AvatarBubble({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
      ),
      child: Text(label, style: const TextStyle(fontSize: 16)),
    );
  }
}

/// Compact gradient header for the mobile layout.
class _MobileHero extends StatelessWidget {
  const _MobileHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        boxShadow: AppShadows.elevated(context, AppColors.brandDeep),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome Back 👋',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Sign in to continue making a difference.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.92),
                ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            children: const [
              _MiniChip(label: '🤝 Community'),
              _MiniChip(label: '💚 Volunteer'),
              _MiniChip(label: '📬 Connect'),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// The elevated login card with form + demo actions.
class _FormArea extends StatelessWidget {
  const _FormArea({
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.obscure,
    required this.submitting,
    required this.error,
    required this.onToggleObscure,
    required this.onSubmit,
    required this.onDemoVolunteer,
    required this.onDemoRequester,
    required this.onForgot,
    required this.onRegister,
    required this.headerVisible,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool obscure;
  final bool submitting;
  final String error;
  final VoidCallback onToggleObscure;
  final VoidCallback onSubmit;
  final VoidCallback? onDemoVolunteer;
  final VoidCallback? onDemoRequester;
  final VoidCallback? onForgot;
  final VoidCallback? onRegister;
  final bool headerVisible;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: AnimatedReveal(
            offset: const Offset(0, 0.045),
            child: AppCard(
              padding: const EdgeInsets.fromLTRB(28, 30, 28, 26),
              radius: AppRadii.xl,
              child: Form(
                key: formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: AppLogo(
                        size: 54,
                        showName: false,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (headerVisible) ...[
                      Text(
                        'Welcome Back 👋',
                        textAlign: TextAlign.center,
                        style: textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Sign in to continue making a difference.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 26),
                    ] else
                      const SizedBox(height: 2),
                    AppTextField(
                      controller: emailController,
                      label: 'Email address',
                      hint: 'you@example.com',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: Validators.email,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      controller: passwordController,
                      label: 'Password',
                      icon: Icons.lock_outline_rounded,
                      enableObscureToggle: true,
                      validator: Validators.password,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => onSubmit(),
                      autofillHints: const [AutofillHints.password],
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: onForgot,
                        child: const Text('Forgot password?'),
                      ),
                    ),
                    if (error.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.errorContainer.withValues(alpha: 0.65),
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
                                error,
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
                      const SizedBox(height: 14),
                    ],
                    PrimaryButton(
                      label: 'Login',
                      icon: Icons.login_rounded,
                      loading: submitting,
                      onPressed: submitting ? null : onSubmit,
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const Expanded(child: Divider()),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Text(
                            'OR',
                            style: textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        const Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 18),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final stack =
                            constraints.maxWidth < 396;
                        final volunteer = SecondaryButton(
                          label: 'Demo Volunteer',
                          icon: Icons.handshake_outlined,
                          expanded: true,
                          onPressed: onDemoVolunteer,
                        );
                        final requester = SecondaryButton(
                          label: 'Demo Requester',
                          icon: Icons.person_search_outlined,
                          expanded: true,
                          onPressed: onDemoRequester,
                        );
                        if (stack) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              volunteer,
                              const SizedBox(height: 10),
                              requester,
                            ],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: volunteer),
                            const SizedBox(width: 10),
                            Expanded(child: requester),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'New to ${AppConstants.appName}?',
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        TextButton(
                          onPressed: onRegister,
                          child: const Text('Create Account'),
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
    );
  }
}