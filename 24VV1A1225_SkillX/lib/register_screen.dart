import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'create_profile_screen.dart';
import 'services/skillx_auth_error.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // ============================================================
  // FORM
  // ============================================================

  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController =
      TextEditingController();

  final TextEditingController _emailController =
      TextEditingController();

  final TextEditingController _passwordController =
      TextEditingController();

  final TextEditingController _confirmPasswordController =
      TextEditingController();

  // ============================================================
  // SUPABASE
  // ============================================================

  final SupabaseClient _supabase = Supabase.instance.client;

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _acceptedTerms = false;
  bool _isRegistering = false;

  // ============================================================
  // REGISTER
  // ============================================================

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!_acceptedTerms) {
      _showMessage(
        'Please accept the Terms & Conditions.',
        isError: true,
      );
      return;
    }

    if (_isRegistering) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isRegistering = true;
    });

    try {
      final fullName = _nameController.text.trim();
      final email = _emailController.text.trim().toLowerCase();
      final password = _passwordController.text;

      // ========================================================
      // 1. CREATE SUPABASE AUTH ACCOUNT
      // ========================================================

      final AuthResponse response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': fullName,
        },
      );

      final User? user = response.user;

      if (user == null) {
        throw const AuthException(
          'Account could not be created.',
        );
      }

      // ========================================================
      // 2. CHECK EMAIL CONFIRMATION
      // ========================================================
      //
      // If Supabase email confirmation is enabled, there will be
      // no active session yet. The user must verify their email
      // and then login.
      //

      if (response.session == null) {
        if (!mounted) {
          return;
        }

        setState(() {
          _isRegistering = false;
        });

        _showMessage(
          'Account created. Please verify your email, then log in.',
        );

        return;
      }

      // ========================================================
      // 3. CREATE / UPDATE PROFILE
      // ========================================================
      //
      // The profile upsert is best effort: the full profile is also
      // saved by CreateProfileScreen right after registration, so a
      // transient failure here must not abandon the new account.

      try {
        await _supabase.from('profiles').upsert(
          {
            'id': user.id,
            'full_name': fullName,
            'email': email,
            'updated_at': DateTime.now().toIso8601String(),
          },
          onConflict: 'id',
        );
      } on Exception catch (e) {
        debugPrint('Register: initial profile upsert failed: $e');
      }

      // ========================================================
      // 4. CREATE DEFAULT USER SETTINGS
      // ========================================================

      try {
        await _supabase.from('user_settings').upsert(
          {
            'user_id': user.id,
            'notifications_enabled': true,
            'show_online_status': true,
            'profile_visibility': 'public',
            'updated_at': DateTime.now().toIso8601String(),
          },
          onConflict: 'user_id',
        );
      } on Exception catch (e) {
        debugPrint('Register: default settings upsert failed: $e');
      }

      // ========================================================
      // 5. MOVE TO CREATE PROFILE
      // ========================================================

      if (!mounted) {
        return;
      }

      setState(() {
        _isRegistering = false;
      });

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const CreateProfileScreen(),
        ),
      );
    } on AuthException catch (e) {
      if (!mounted) {
        return;
      }

      String message = e.message;

      final lowerMessage = e.message.toLowerCase();

      if (lowerMessage.contains('already registered') ||
          lowerMessage.contains('already exists') ||
          lowerMessage.contains('user already registered') ||
          lowerMessage.contains('email already')) {
        message = 'An account with this email already exists.';
      } else if (lowerMessage.contains('email provider disallowed')) {
        message = 'This email provider is not allowed.';
      } else if (lowerMessage.contains('a valid email')) {
        message = 'Please enter a valid email address.';
      } else if (lowerMessage.contains('unauthorized')) {
        message = 'Registration is not allowed right now.';
      } else if (lowerMessage.contains('password')) {
        message = 'Choose a stronger password (at least 6 characters).';
      } else {
        message = 'Registration failed. Please try again.';
      }

      _showMessage(
        message,
        isError: true,
      );
    } on PostgrestException catch (e) {
      if (!mounted) {
        return;
      }

      debugPrint('Register: post-auth database error: $e');
      _showMessage(
        'Your account was created. Please complete your profile.',
        isError: false,
      );
    } on Exception catch (e) {
      if (!mounted) {
        return;
      }

      final failure = SkillXAuthError.from(e)..log('register');
      _showMessage(
        failure.failure == SkillXAuthFailure.unreachableBackend
            ? failure.userMessage
            : 'Registration failed. Please try again.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isRegistering = false;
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
  // FIELD LABEL
  // ============================================================

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: SkillXTypography.labelLarge.copyWith(fontSize: 13),
    );
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // ============================================================
  // UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SkillXColors.background,

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: SkillXColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: IconButton(
            onPressed: _isRegistering
                ? null
                : () {
                    Navigator.pop(context);
                  },
            style: IconButton.styleFrom(
              backgroundColor: SkillXColors.surface,
              side: const BorderSide(color: SkillXColors.border),
            ),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
      ),

      body: Stack(
        children: [
          // Soft brand wash
          Positioned(
            top: -80,
            right: -70,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                color: SkillXColors.purple.withValues(alpha: 0.07),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            left: -60,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                color: SkillXColors.blue.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 30),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ==================================================
                    // HEADER CARD
                    // ==================================================

                    Reveal(
                      child: SkillXCard(
                        padding: const EdgeInsets.all(22),
                        radius: 24,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 50,
                                  height: 50,
                                  decoration: BoxDecoration(
                                    gradient: SkillXColors.linear(
                                        SkillXColors.gradientBluePurple),
                                    borderRadius: BorderRadius.circular(15),
                                    boxShadow: [
                                      BoxShadow(
                                        color: SkillXColors.blue
                                            .withValues(alpha: 0.3),
                                        blurRadius: 12,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.person_add_alt_1_rounded,
                                    color: Colors.white,
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Create your account',
                                        style:
                                            SkillXTypography.headlineMedium,
                                      ),
                                      SizedBox(height: 3),
                                      Text(
                                        'Join SkillX in a few steps',
                                        style: SkillXTypography.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // ==================================================
                    // FULL NAME
                    // ==================================================

                    _fieldLabel('Full name'),
                    const SizedBox(height: 8),

                    SkillXTextField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      hint: 'Enter your full name',
                      icon: Icons.person_outline_rounded,
                      enabled: !_isRegistering,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter your name';
                        }
                        if (value.trim().length < 2) {
                          return 'Name must contain at least 2 characters';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    // ==================================================
                    // EMAIL
                    // ==================================================

                    _fieldLabel('Email address'),
                    const SizedBox(height: 8),

                    SkillXTextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      hint: 'Enter your email',
                      icon: Icons.email_outlined,
                      enabled: !_isRegistering,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter your email';
                        }
                        final emailRegex = RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        );
                        if (!emailRegex.hasMatch(value.trim())) {
                          return 'Please enter a valid email';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    // ==================================================
                    // PASSWORD
                    // ==================================================

                    _fieldLabel('Password'),
                    const SizedBox(height: 8),

                    SkillXTextField(
                      controller: _passwordController,
                      obscure: _obscurePassword,
                      hint: 'Create a password',
                      icon: Icons.lock_outline_rounded,
                      enabled: !_isRegistering,
                      suffixIcon: _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      onToggleObscure: () {
                        if (!_isRegistering) {
                          setState(() =>
                              _obscurePassword = !_obscurePassword);
                        }
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please create a password';
                        }
                        if (value.length < 6) {
                          return 'Password must contain at least 6 characters';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    // ==================================================
                    // CONFIRM PASSWORD
                    // ==================================================

                    _fieldLabel('Confirm password'),
                    const SizedBox(height: 8),

                    SkillXTextField(
                      controller: _confirmPasswordController,
                      obscure: _obscureConfirmPassword,
                      hint: 'Enter your password again',
                      icon: Icons.lock_reset_outlined,
                      enabled: !_isRegistering,
                      suffixIcon: _obscureConfirmPassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      onToggleObscure: () {
                        if (!_isRegistering) {
                          setState(() => _obscureConfirmPassword =
                              !_obscureConfirmPassword);
                        }
                      },
                      onSubmitted: (_) => _register(),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please confirm your password';
                        }
                        if (value != _passwordController.text) {
                          return 'Passwords do not match';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    // ==================================================
                    // TERMS
                    // ==================================================

                    InkWell(
                      onTap: _isRegistering
                          ? null
                          : () {
                              setState(() {
                                _acceptedTerms = !_acceptedTerms;
                              });
                            },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: SkillXColors.surfaceSoft,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _acceptedTerms
                                ? SkillXColors.blue.withValues(alpha: 0.6)
                                : SkillXColors.border,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AnimatedContainer(
                              duration: SkillXAnim.quick,
                              curve: SkillXAnim.pop,
                              margin: const EdgeInsets.only(top: 8),
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: _acceptedTerms
                                    ? SkillXColors.blue
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(
                                  color: _acceptedTerms
                                      ? SkillXColors.blue
                                      : SkillXColors.borderStrong,
                                  width: 1.5,
                                ),
                              ),
                              child: _acceptedTerms
                                  ? const Icon(
                                      Icons.check_rounded,
                                      color: Colors.white,
                                      size: 15,
                                    )
                                  : null,
                            ),
                            Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.only(top: 10, right: 7),
                                child: Text(
                                  'I agree to the Terms & Conditions and Privacy Policy.',
                                  style: SkillXTypography.bodySmall
                                      .copyWith(fontSize: 12.5),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // ==================================================
                    // CREATE ACCOUNT
                    // ==================================================

                    SkillXButton(
                      onPressed: _isRegistering ? null : _register,
                      type: SkillXButtonType.gradient,
                      gradient: SkillXColors.gradientPurplePink,
                      loading: _isRegistering,
                      height: 56,
                      radius: 18,
                      child: !_isRegistering
                          ? const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('Create Account'),
                                SizedBox(width: 9),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 20,
                                ),
                              ],
                            )
                          : const Text('Creating account...'),
                    ),

                    const SizedBox(height: 23),

                    // ==================================================
                    // LOGIN LINK
                    // ==================================================

                    SkillXCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      radius: 18,
                      borderColor: SkillXColors.border,
                      shadow: false,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              'Already have an account?',
                              style: SkillXTypography.bodySmall.copyWith(
                                color: SkillXColors.textSecondary,
                              ),
                            ),
                          ),
                          SkillXTextButton(
                            label: 'Login',
                            onPressed: _isRegistering
                                ? null
                                : () {
                                    Navigator.pop(context);
                                  },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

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
          ),
        ],
      ),
    );
  }
}