import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'admin_dashboard_screen.dart';
import 'config/skillx_config.dart';
import 'create_profile_screen.dart';
import 'database/session_service.dart';
import 'home_screen.dart';
import 'register_screen.dart';
import 'services/skillx_auth_error.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const String adminEmail = SkillXConfig.adminEmail;

  final _formKey = GlobalKey<FormState>();

  final TextEditingController _emailController =
      TextEditingController();

  final TextEditingController _passwordController =
      TextEditingController();

  final SupabaseClient _supabase = Supabase.instance.client;

  bool _obscurePassword = true;
  bool _isLoggingIn = false;
  bool _isResettingPassword = false;

  // ============================================================
  // LOGIN
  // ============================================================

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_isLoggingIn || _isResettingPassword) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoggingIn = true;
    });

    try {
      final email = _emailController.text.trim().toLowerCase();
      final password = _passwordController.text;

      // --------------------------------------------------------
      // SUPABASE AUTH
      // --------------------------------------------------------

      final AuthResponse response =
          await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final User? user = response.user;

      if (user == null) {
        _showMessage(
          'Login failed. Please check your credentials.',
          isError: true,
        );
        return;
      }

      // --------------------------------------------------------
      // ADMIN LOGIN
      // --------------------------------------------------------

      if (user.email?.toLowerCase() == adminEmail) {
        // Refresh the in-memory session snapshot used by the legacy
        // admin diagnostics screens. Authentication itself is Supabase.
        SessionService.startSession(
          userId: user.id,
          userName: 'SkillX Admin',
          userEmail: user.email ?? '',
          userRole: 'admin',
        );

        if (!mounted) {
          return;
        }

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => const AdminDashboardScreen(),
          ),
          (route) => false,
        );

        return;
      }

      // --------------------------------------------------------
      // STUDENT PROFILE CHECK
      // --------------------------------------------------------
      //
      // Authentication has already succeeded at this point, so a failure
      // reading the profile must not be reported as a login failure.

      Map<String, dynamic>? profileResponse;

      try {
        profileResponse = await _supabase
            .from('profiles')
            .select('id, full_name, email')
            .eq('id', user.id)
            .maybeSingle();
      } on Object catch (error) {
        debugPrint('Login: profile lookup failed: $error');

        // Fall through to onboarding rather than blocking the user.
        profileResponse = null;
      }

      if (profileResponse == null) {
        // Authenticated account is fine but onboarding was not finished.
        if (!mounted) {
          return;
        }

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => const CreateProfileScreen(),
          ),
          (route) => false,
        );

        return;
      }

      // --------------------------------------------------------
      // OPEN HOME
      // --------------------------------------------------------

      if (!mounted) {
        return;
      }

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const HomeScreen(),
        ),
        (route) => false,
      );
    } on Object catch (error) {
      final failure = SkillXAuthError.from(error)..log('login');

      _showMessage(
        failure.userMessage,
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoggingIn = false;
        });
      }
    }
  }

  // ============================================================
  // FORGOT PASSWORD
  // ============================================================

  Future<void> _forgotPassword() async {
    if (_isLoggingIn || _isResettingPassword) {
      return;
    }

    final email = _emailController.text.trim().toLowerCase();

    if (email.isEmpty) {
      _showMessage(
        'Enter your email address first.',
        isError: true,
      );
      return;
    }

    if (!email.contains('@') || !email.contains('.')) {
      _showMessage(
        'Please enter a valid email address.',
        isError: true,
      );
      return;
    }

    setState(() {
      _isResettingPassword = true;
    });

    try {
      // The redirect is intentionally omitted: on mobile it cannot be used,
      // and the Supabase project's configured redirect works for web/email.
      await _supabase.auth.resetPasswordForEmail(email);

      if (!mounted) {
        return;
      }

      _showMessage(
        'Password reset instructions have been sent to your email.',
      );
    } on Object catch (error) {
      final failure = SkillXAuthError.from(error)..log('reset-password');

      _showMessage(
        failure.failure == SkillXAuthFailure.unreachableBackend
            ? failure.userMessage
            : 'Could not send the password reset email. Please try again.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isResettingPassword = false;
        });
      }
    }
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: isError ? SkillXColors.red : SkillXColors.green,
        ),
      );
  }

  // ============================================================
  // REGISTER
  // ============================================================

  void _openRegister() {
    if (_isLoggingIn || _isResettingPassword) {
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const RegisterScreen(),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ============================================================
  // UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final bool isBusy =
        _isLoggingIn || _isResettingPassword;

    return Scaffold(
      backgroundColor: SkillXColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            // Gradient hero wash at the top
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 280,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: const [
                      SkillXColors.blue,
                      SkillXColors.purple,
                      SkillXColors.pink,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(44),
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: -60,
                      right: -40,
                      child: Container(
                        width: 180,
                        height: 180,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.10),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -70,
                      left: -50,
                      child: Container(
                        width: 170,
                        height: 170,
                        decoration: BoxDecoration(
                          color: SkillXColors.yellow.withValues(alpha: 0.13),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 30),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ------------------------------------------------
                    // BRAND + HERO
                    // ------------------------------------------------

                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.swap_horiz_rounded,
                            color: SkillXColors.purple,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'SKILLX',
                          style: TextStyle(
                            fontFamily: SkillXFonts.display,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 26),

                    // Keyed to retrigger reveal animation.
                    PopIn(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Welcome back!',
                            style: TextStyle(
                              fontFamily: SkillXFonts.display,
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.8,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Sign in to continue your SkillX journey.',
                            style: SkillXTypography.bodyMedium.copyWith(
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 36),

                    // ------------------------------------------------
                    // LOGIN CARD
                    // ------------------------------------------------

                    Reveal(
                      child: SkillXCard(
                        padding: const EdgeInsets.all(22),
                        radius: 24,
                        shadow: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    gradient:
                                        SkillXColors.linear(SkillXColors.gradientPurplePink),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.waving_hand_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 13),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Login',
                                      style: SkillXTypography.headlineSmall,
                                    ),
                                    Text(
                                      'Glad to see you again 👋',
                                      style: SkillXTypography.bodySmall.copyWith(
                                        color: SkillXColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            const SizedBox(height: 24),

                            _buildEmailLabel(),
                            const SizedBox(height: 8),
                            _buildEmailField(isBusy),

                            const SizedBox(height: 19),

                            _buildPasswordLabel(),
                            const SizedBox(height: 8),
                            _buildPasswordField(isBusy),

                            const SizedBox(height: 6),

                            // Forgot password
                            Align(
                              alignment: Alignment.centerRight,
                              child: SkillXTextButton(
                                label: _isResettingPassword
                                    ? 'Sending...'
                                    : 'Forgot password?',
                                color: SkillXColors.blue,
                                onPressed: isBusy ? null : _forgotPassword,
                              ),
                            ),

                            const SizedBox(height: 14),

                            // Login button
                            SkillXButton(
                              onPressed: isBusy ? null : _login,
                              type: SkillXButtonType.gradient,
                              gradient: SkillXColors.gradientBluePurple,
                              loading: _isLoggingIn,
                              height: 56,
                              radius: 18,
                              child: !_isLoggingIn
                                  ? const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text('Login'),
                                        SizedBox(width: 9),
                                        Icon(
                                          Icons.arrow_forward_rounded,
                                          size: 20,
                                        ),
                                      ],
                                    )
                                  : const Text('Logging in...'),
                            ),

                            const SizedBox(height: 22),

                            // Divider
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    height: 1,
                                    color: SkillXColors.border,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 13),
                                  child: Text(
                                    'NEW HERE?',
                                    style: SkillXTypography.labelSmall.copyWith(
                                      letterSpacing: 1.2,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Container(
                                    height: 1,
                                    color: SkillXColors.border,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 18),

                            // Register CTA
                            SizedBox(
                              width: double.infinity,
                              child: SkillXButton(
                                onPressed: isBusy ? null : _openRegister,
                                type: SkillXButtonType.secondary,
                                height: 50,
                                radius: 16,
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      "Don't have an account? ",
                                      style: TextStyle(
                                        color: SkillXColors.textSecondary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      'Register',
                                      style: TextStyle(
                                        color: SkillXColors.blue,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 26),

                    const Center(
                      child: Text(
                        'LEARN • SHARE • GROW',
                        style: TextStyle(
                          fontFamily: SkillXFonts.body,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                          color: SkillXColors.textTertiary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmailLabel() {
    return Text(
      'Email address',
      style: SkillXTypography.labelLarge.copyWith(
        fontSize: 13,
        color: SkillXColors.textPrimary,
      ),
    );
  }

  Widget _buildEmailField(bool isBusy) {
    return SkillXTextField(
      controller: _emailController,
      keyboardType: TextInputType.emailAddress,
      hint: 'Enter your email',
      icon: Icons.email_outlined,
      enabled: !isBusy,
      onChanged: (_) => setState(() {}),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter your email';
        }
        if (!value.contains('@') || !value.contains('.')) {
          return 'Please enter a valid email';
        }
        return null;
      },
    );
  }

  Widget _buildPasswordLabel() {
    return Text(
      'Password',
      style: SkillXTypography.labelLarge.copyWith(
        fontSize: 13,
        color: SkillXColors.textPrimary,
      ),
    );
  }

  Widget _buildPasswordField(bool isBusy) {
    return SkillXTextField(
      controller: _passwordController,
      obscure: _obscurePassword,
      keyboardType: TextInputType.text,
      hint: 'Enter your password',
      icon: Icons.lock_outline_rounded,
      enabled: !isBusy,
      suffixIcon: _obscurePassword
          ? Icons.visibility_outlined
          : Icons.visibility_off_outlined,
      onToggleObscure: () {
        if (!isBusy) {
          setState(() => _obscurePassword = !_obscurePassword);
        }
      },
      onChanged: (_) => setState(() {}),
      onSubmitted: (_) => _login(),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please enter your password';
        }
        if (value.length < 6) {
          return 'Password must contain at least 6 characters';
        }
        return null;
      },
    );
  }
}