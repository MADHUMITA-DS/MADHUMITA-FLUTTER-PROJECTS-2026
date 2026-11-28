import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'auth_service.dart';
import 'signup_screen.dart';
import 'home_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController emailController = TextEditingController();

  final TextEditingController passwordController = TextEditingController();

  bool obscurePassword = true;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

 Future<void> login() async {
  if (!_formKey.currentState!.validate()) {
    return;
  }

  try {
    await AuthService.login(
      email: emailController.text,
      password: passwordController.text,
    );

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const HomeScreen(),
      ),
    );
  } on FirebaseAuthException catch (e) {
    if (!mounted) return;

    String message = 'Login failed.';

    if (e.code == 'user-not-found') {
      message = 'No account found with this email.';
    } else if (e.code == 'wrong-password') {
      message = 'Incorrect password.';
    } else if (e.code == 'invalid-credential') {
      message = 'Incorrect email or password.';
    } else if (e.code == 'invalid-email') {
      message = 'Please enter a valid email address.';
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  } catch (e) {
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

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),

            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),

              child: Column(
                children: [
                  // ============================
                  // LOGO
                  // ============================
                  Container(
                    width: 95,
                    height: 95,

                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      shape: BoxShape.circle,

                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryColor.withOpacity(0.20),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),

                    child: const Icon(
                      Icons.volunteer_activism,
                      size: 52,
                      color: AppTheme.secondaryColor,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ============================
                  // APP NAME
                  // ============================
                  const Text(
                    'VastraDaan',

                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),

                  const SizedBox(height: 6),

                  const Text(
                    'Share Clothes. Spread Hope.',

                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.secondaryColor,
                    ),
                  ),

                  const SizedBox(height: 32),

                  // ============================
                  // LOGIN CARD
                  // ============================
                  Container(
                    padding: const EdgeInsets.all(28),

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
                          // Welcome
                          const Text(
                            'Welcome Back!',

                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),

                          const SizedBox(height: 8),

                          const Text(
                            'Login to continue your journey of kindness.',

                            style: TextStyle(
                              color: AppTheme.secondaryTextColor,
                              fontSize: 14,
                            ),
                          ),

                          const SizedBox(height: 28),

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

                          const SizedBox(height: 8),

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
                                return 'Please enter a valid email';
                              }

                              return null;
                            },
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

                          const SizedBox(height: 8),

                          TextFormField(
                            controller: passwordController,

                            obscureText: obscurePassword,

                            decoration: InputDecoration(
                              hintText: 'Enter your password',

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
                                return 'Please enter your password';
                              }

                              if (value.length < 6) {
                                return 'Password must contain at least 6 characters';
                              }

                              return null;
                            },
                          ),

                          // ============================
                          // FORGOT PASSWORD
                          // ============================
                          Align(
                            alignment: Alignment.centerRight,

                            child: TextButton(
                              onPressed: () {
                                // Forgot password
                                // functionality will be
                                // added later.
                              },

                              child: const Text('Forgot Password?'),
                            ),
                          ),

                          const SizedBox(height: 10),

                          // ============================
                          // LOGIN BUTTON
                          // ============================
                          SizedBox(
                            width: double.infinity,
                            height: 54,

                            child: ElevatedButton(
                              onPressed: login,

                              child: const Text(
                                'Login',

                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          // ============================
                          // SIGN UP
                          // ============================
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,

                            children: [
                              const Text(
                                "Don't have an account?",

                                style: TextStyle(
                                  color: AppTheme.secondaryTextColor,
                                ),
                              ),

                              TextButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const SignupScreen(),
                                    ),
                                  );
                                },

                                child: const Text(
                                  'Sign Up',

                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  // ============================
                  // BOTTOM MESSAGE
                  // ============================
                  const Text(
                    'Together, we can give clothes a second life. ❤️',

                    textAlign: TextAlign.center,

                    style: TextStyle(
                      color: AppTheme.primaryColor,
                      fontSize: 14,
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
}
