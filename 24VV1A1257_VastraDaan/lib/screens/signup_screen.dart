import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'auth_service.dart';
import 'login_screen.dart';
import 'home_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool obscurePassword = true;
  bool obscureConfirmPassword = true;

  String selectedRole = 'Donor';

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> createAccount() async {
  if (!_formKey.currentState!.validate()) {
    return;
  }

  print('CREATE ACCOUNT BUTTON CLICKED');

  try {
    print('STARTING FIREBASE SIGNUP');

    await AuthService.signup(
      name: nameController.text,
      email: emailController.text,
      password: passwordController.text,
      phone: phoneController.text,
      role: selectedRole,
    );

    print('FIREBASE SIGNUP SUCCESS');

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Account created successfully!'),
      ),
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const HomeScreen(),
      ),
    );
  } on FirebaseAuthException catch (e) {
    print('FIREBASE AUTH ERROR: ${e.code}');
    print(e.message);

    if (!mounted) return;

    String message = 'Account creation failed.';

    if (e.code == 'email-already-in-use') {
      message = 'This email is already registered.';
    } else if (e.code == 'weak-password') {
      message = 'Password is too weak.';
    } else if (e.code == 'invalid-email') {
      message = 'Please enter a valid email address.';
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  } catch (e) {
    print('ERROR: $e');

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Error: $e'),
      ),
    );
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'Create Account',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 30),

          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),

              child: Column(
                children: [
                  // ============================
                  // LOGO
                  // ============================
                  Container(
                    width: 80,
                    height: 80,

                    decoration: const BoxDecoration(
                      color: AppTheme.primaryColor,
                      shape: BoxShape.circle,
                    ),

                    child: const Icon(
                      Icons.volunteer_activism,
                      size: 42,
                      color: AppTheme.secondaryColor,
                    ),
                  ),

                  const SizedBox(height: 15),

                  const Text(
                    'Join VastraDaan ❤️',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),

                  const SizedBox(height: 6),

                  const Text(
                    'Be a part of a community that cares.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.secondaryTextColor),
                  ),

                  const SizedBox(height: 25),

                  // ============================
                  // FORM CARD
                  // ============================
                  Container(
                    padding: const EdgeInsets.all(26),

                    decoration: BoxDecoration(
                      color: AppTheme.cardColor,

                      borderRadius: BorderRadius.circular(25),

                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.07),
                          blurRadius: 25,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),

                    child: Form(
                      key: _formKey,

                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [
                          const Text(
                            'Your Details',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),

                          const SizedBox(height: 20),

                          // ============================
                          // FULL NAME
                          // ============================
                          const Text(
                            'Full Name',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),

                          const SizedBox(height: 7),

                          TextFormField(
                            controller: nameController,

                            decoration: const InputDecoration(
                              hintText: 'Enter your full name',
                              prefixIcon: Icon(Icons.person_outline),
                            ),

                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter your name';
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 17),

                          // ============================
                          // EMAIL
                          // ============================
                          const Text(
                            'Email',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),

                          const SizedBox(height: 7),

                          TextFormField(
                            controller: emailController,

                            keyboardType: TextInputType.emailAddress,

                            decoration: const InputDecoration(
                              hintText: 'Enter your email',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),

                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your email';
                              }

                              if (!value.contains('@')) {
                                return 'Enter a valid email';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 17),

                          // ============================
                          // PHONE
                          // ============================
                          const Text(
                            'Phone Number',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),

                          const SizedBox(height: 7),

                          TextFormField(
                            controller: phoneController,

                            keyboardType: TextInputType.phone,

                            maxLength: 10,

                            decoration: const InputDecoration(
                              hintText: '10-digit phone number',
                              prefixIcon: Icon(Icons.phone_outlined),
                              counterText: '',
                            ),

                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter phone number';
                              }

                              if (value.length != 10) {
                                return 'Enter a valid 10-digit number';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 17),

                          // ============================
                          // ACCOUNT TYPE
                          // ============================
                          const Text(
                            'I want to',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),

                          const SizedBox(height: 10),

                          Row(
                            children: [
                              Expanded(
                                child: _roleCard(
                                  title: 'Donate',
                                  subtitle: 'Give clothes',
                                  icon: Icons.volunteer_activism,
                                  value: 'Donor',
                                ),
                              ),

                              const SizedBox(width: 12),

                              Expanded(
                                child: _roleCard(
                                  title: 'Receive',
                                  subtitle: 'Find clothes',
                                  icon: Icons.favorite_outline,
                                  value: 'Receiver',
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // ============================
                          // PASSWORD
                          // ============================
                          const Text(
                            'Password',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),

                          const SizedBox(height: 7),

                          TextFormField(
                            controller: passwordController,

                            obscureText: obscurePassword,

                            decoration: InputDecoration(
                              hintText: 'Create a password',

                              prefixIcon: const Icon(Icons.lock_outline),

                              suffixIcon: IconButton(
                                onPressed: () {
                                  setState(() {
                                    obscurePassword = !obscurePassword;
                                  });
                                },

                                icon: Icon(
                                  obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                              ),
                            ),

                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please create a password';
                              }

                              if (value.length < 6) {
                                return 'Use at least 6 characters';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 17),

                          // ============================
                          // CONFIRM PASSWORD
                          // ============================
                          const Text(
                            'Confirm Password',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),

                          const SizedBox(height: 7),

                          TextFormField(
                            controller: confirmPasswordController,

                            obscureText: obscureConfirmPassword,

                            decoration: InputDecoration(
                              hintText: 'Re-enter your password',

                              prefixIcon: const Icon(Icons.lock_reset_outlined),

                              suffixIcon: IconButton(
                                onPressed: () {
                                  setState(() {
                                    obscureConfirmPassword =
                                        !obscureConfirmPassword;
                                  });
                                },

                                icon: Icon(
                                  obscureConfirmPassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                              ),
                            ),

                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please confirm your password';
                              }

                              if (value != passwordController.text) {
                                return 'Passwords do not match';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 25),

                          // ============================
                          // CREATE ACCOUNT
                          // ============================
                          SizedBox(
                            width: double.infinity,
                            height: 54,

                            child: ElevatedButton.icon(
                              onPressed: createAccount,

                              icon: const Icon(Icons.favorite),

                              label: const Text(
                                'Create Account',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 18),

                          // ============================
                          // LOGIN LINK
                          // ============================
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,

                            children: [
                              const Text(
                                'Already have an account?',
                                style: TextStyle(
                                  color: AppTheme.secondaryTextColor,
                                ),
                              ),

                              TextButton(
                                onPressed: () {
                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const LoginScreen(),
                                    ),
                                  );
                                },

                                child: const Text(
                                  'Login',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    'Every donation can make a difference. 🌈',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.primaryColor,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // ROLE CARD
  // ==========================================================

  Widget _roleCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required String value,
  }) {
    final bool selected = selectedRole == value;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedRole = value;
        });
      },

      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),

        padding: const EdgeInsets.all(14),

        decoration: BoxDecoration(
          color: selected ? AppTheme.softPink : AppTheme.backgroundColor,

          borderRadius: BorderRadius.circular(16),

          border: Border.all(
            color: selected ? AppTheme.primaryColor : Colors.transparent,

            width: 2,
          ),
        ),

        child: Column(
          children: [
            Icon(
              icon,
              size: 30,
              color: selected
                  ? AppTheme.primaryColor
                  : AppTheme.secondaryTextColor,
            ),

            const SizedBox(height: 7),

            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: selected ? AppTheme.primaryColor : AppTheme.textColor,
              ),
            ),

            const SizedBox(height: 3),

            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.secondaryTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
