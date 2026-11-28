import 'dart:typed_data';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'models.dart';
import 'repository.dart';
import 'theme.dart';

final appRepositoryProvider = ChangeNotifierProvider<AppRepository>(
  (ref) => AppRepository(),
);

class GreenPointsApp extends StatelessWidget {
  const GreenPointsApp({
    this.firebaseConfigurationError,
    this.firebaseInitialization,
    super.key,
  });

  final String? firebaseConfigurationError;
  final Future<String?>? firebaseInitialization;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      child: MaterialApp(
        title: 'Green Points & Rewards',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: AppEntryScreen(
          firebaseConfigurationError: firebaseConfigurationError,
          firebaseInitialization: firebaseInitialization,
        ),
      ),
    );
  }
}

class GradientActionButton extends StatelessWidget {
  const GradientActionButton({
    required this.onPressed,
    required this.child,
    this.minimumHeight = 48,
    this.gradient = AppGradients.primary,
    this.width,
    super.key,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final double minimumHeight;
  final Gradient gradient;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(16);
    return SizedBox(
      width: width ?? double.infinity,
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        child: Ink(
          decoration: BoxDecoration(
            gradient: onPressed == null
                ? const LinearGradient(
                    colors: [AppColors.secondarySurface, AppColors.card],
                  )
                : gradient,
            borderRadius: borderRadius,
            boxShadow: onPressed == null
                ? null
                : const [
                    BoxShadow(
                      color: AppColors.cardShadow,
                      blurRadius: 16,
                      offset: Offset(0, 7),
                    ),
                  ],
          ),
          child: InkWell(
            borderRadius: borderRadius,
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minimumHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Center(
                  child: DefaultTextStyle(
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontWeight: FontWeight.w700,
                    ),
                    child: child,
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

class AppEntryScreen extends ConsumerStatefulWidget {
  const AppEntryScreen({
    this.firebaseConfigurationError,
    this.firebaseInitialization,
    super.key,
  });

  final String? firebaseConfigurationError;
  final Future<String?>? firebaseInitialization;

  @override
  ConsumerState<AppEntryScreen> createState() => _AppEntryScreenState();
}

class _AppEntryScreenState extends ConsumerState<AppEntryScreen> {
  bool _splashComplete = false;
  bool _authReady = false;
  bool _startupReady = false;
  String? _configurationError;

  @override
  void initState() {
    super.initState();
    _configurationError = widget.firebaseConfigurationError;
    if (_configurationError == null) {
      Future<void>.microtask(_initializeAppState);
    } else {
      _authReady = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final repository = _startupReady && _configurationError == null
        ? ref.watch(appRepositoryProvider)
        : null;
    Widget screen;
    if (!_startupReady) {
      screen = SplashScreen(
        key: const ValueKey('startup-splash'),
        onComplete: _completeSplash,
      );
    } else if (_configurationError != null) {
      screen = FirebaseSetupScreen(message: _configurationError!);
    } else if (repository!.loadError != null) {
      screen = FirebaseSetupScreen(message: repository.loadError!);
    } else if (repository.currentUser == null) {
      screen = const AuthScreen();
    } else {
      screen = const AppShell();
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: screen,
    );
  }

  void _completeSplash() {
    _splashComplete = true;
    _tryFinishStartup();
  }

  Future<void> _initializeAppState() async {
    var configurationError = _configurationError;
    if (widget.firebaseInitialization != null) {
      configurationError = await widget.firebaseInitialization!;
    }

    if (configurationError == null) {
      try {
        await ref.read(appRepositoryProvider).initialize();
      } catch (error) {
        configurationError =
            'Firebase initialization failed. Please check your Firebase configuration. $error';
      }
    }

    if (mounted) {
      setState(() {
        _configurationError = configurationError;
        _authReady = true;
      });
      _tryFinishStartup();
    }
  }

  void _tryFinishStartup() {
    if (!_splashComplete || !_authReady || _startupReady || !mounted) return;
    setState(() => _startupReady = true);
  }
}

class FirebaseSetupScreen extends StatelessWidget {
  const FirebaseSetupScreen({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 56,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Connect Firebase to continue',
                  style: AppTextStyles.title,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  style: AppTextStyles.body,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Create or select a Firebase project, enable Email/Password Authentication, create Firestore and Storage, then run `flutterfire configure` and add the generated platform configuration. Deploy the included Firestore/Storage rules and Cloud Functions before using points or rewards.',
                  style: AppTextStyles.body,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({required this.onComplete, super.key});

  final VoidCallback onComplete;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _copyOpacity;
  late final Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _logoOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.55, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.72, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, 0.68, curve: Curves.easeOutBack),
      ),
    );
    _copyOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.35, 0.8, curve: Curves.easeOut),
    );
    _glow = Tween<double>(
      begin: 0.12,
      end: 0.3,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete();
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.midnight,
              AppColors.deepPurple,
              AppColors.royalBlue,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: AnimatedBuilder(
                animation: _glow,
                builder: (context, child) => Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.electricViolet.withValues(alpha: _glow.value),
                        AppColors.electricViolet.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FadeTransition(
                      opacity: _logoOpacity,
                      child: ScaleTransition(
                        scale: _logoScale,
                        child: Container(
                          width: 116,
                          height: 116,
                          decoration: BoxDecoration(
                            gradient: AppGradients.secondary,
                            borderRadius: BorderRadius.circular(36),
                            border: Border.all(
                              color: AppColors.primaryText.withValues(
                                alpha: 0.2,
                              ),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.accentPink.withValues(
                                  alpha: _glow.value,
                                ),
                                blurRadius: 42,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.eco_rounded,
                            size: 62,
                            color: AppColors.primaryText,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    FadeTransition(
                      opacity: _copyOpacity,
                      child: Column(
                        children: [
                          const Text(
                            'Green Points & Rewards',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.primaryText,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Small Actions. Greener Future.',
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.secondaryText,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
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
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  int _pageIndex = 1;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      OnboardingPage(
        onNavigateToAuth: (index) => setState(() => _pageIndex = index),
      ),
      LoginScreen(
        onNavigateToRegister: (index) => setState(() => _pageIndex = index),
      ),
      RegisterScreen(
        onNavigateToLogin: (index) => setState(() => _pageIndex = index),
      ),
    ];

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppGradients.auth),
        child: pages[_pageIndex],
      ),
      bottomNavigationBar: _pageIndex == 0
          ? null
          : NavigationBar(
              selectedIndex: _pageIndex == 1 ? 0 : 1,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.login_rounded),
                  label: 'Login',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_add_alt_1_rounded),
                  label: 'Register',
                ),
              ],
              onDestinationSelected: (index) {
                setState(() => _pageIndex = index == 0 ? 1 : 2);
              },
            ),
    );
  }
}

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({required this.onNavigateToAuth, super.key});

  final void Function(int index) onNavigateToAuth;

  @override
  Widget build(BuildContext context) {
    final pages = [
      {
        'icon': '🌍',
        'title': 'Protect the planet',
        'text': 'Build everyday habits that reduce waste, conserve energy, and bring nature closer to home.',
      },
      {
        'icon': '🏆',
        'title': 'Earn Green Points',
        'text': 'Complete verified eco actions and unlock rewards that match your sustainable lifestyle.',
      },
      {
        'icon': '🎁',
        'title': 'Redeem and track progress',
        'text': 'See your impact, redeem lifestyle rewards, and stay motivated with friendly challenges.',
      },
    ];

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  itemCount: pages.length,
                  itemBuilder: (context, index) {
                    final page = pages[index];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            gradient: AppGradients.secondary,
                            borderRadius: BorderRadius.circular(36),
                          ),
                          child: Center(
                            child: Text(
                              page['icon'] as String,
                              style: const TextStyle(fontSize: 64),
                            ),
                          ),
                        ),
                        const SizedBox(height: 30),
                        Text(
                          page['title'] as String,
                          style: AppTextStyles.headline,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          page['text'] as String,
                          style: AppTextStyles.body,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => _openAuth(context, 1),
                    child: const Text('Skip'),
                  ),
                  GradientActionButton(
                    onPressed: () => _openAuth(context, 1),
                    width: 160,
                    minimumHeight: 52,
                    child: const Text('Next'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openAuth(BuildContext context, int index) {
    onNavigateToAuth(index);
  }
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({required this.onNavigateToRegister, super.key});

  final void Function(int index) onNavigateToRegister;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const SizedBox(height: 36),
              Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  gradient: AppGradients.secondary,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.cardShadow,
                      blurRadius: 28,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.eco_rounded,
                  color: AppColors.primaryText,
                  size: 48,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Welcome back',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryText,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Log in to continue your eco journey',
                style: AppTextStyles.body,
              ),
              const SizedBox(height: 24),
              if (_error != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.errorSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: (value) => AppRepository.isValidEmail(value ?? '')
                    ? null
                    : 'Enter a valid email address.',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscure,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure ? Icons.visibility : Icons.visibility_off,
                    ),
                  ),
                ),
                validator: (value) => (value?.isNotEmpty ?? false)
                    ? null
                    : 'Enter your password.',
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _isLoading
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ForgotPasswordScreen(),
                          ),
                        ),
                  child: const Text('Forgot password?'),
                ),
              ),
              const SizedBox(height: 18),
              GradientActionButton(
                onPressed: _isLoading ? null : _signIn,
                minimumHeight: 52,
                child: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primaryText,
                        ),
                      )
                    : const Text('Log In'),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('New here?'),
                  TextButton(
                    onPressed: () => _goToRegister(context),
                    child: const Text('Create account'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      await ref
          .read(appRepositoryProvider)
          .signIn(
            email: _emailController.text,
            password: _passwordController.text,
          );
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _error = _authErrorMessage(error));
    } catch (error) {
      if (mounted) setState(() => _error = 'Sign-in failed: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _goToRegister(BuildContext context) {
    widget.onNavigateToRegister(2);
  }
}

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  String? _error;
  String? _success;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reset password')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Icon(
                Icons.lock_reset_rounded,
                size: 56,
                color: AppColors.primary,
              ),
              const SizedBox(height: 18),
              const Text(
                'Forgot your password?',
                style: AppTextStyles.title,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Enter your account email and we will send a reset link.',
                style: AppTextStyles.body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              if (_error != null)
                Text(_error!, style: const TextStyle(color: AppColors.error)),
              if (_success != null)
                Text(
                  _success!,
                  style: const TextStyle(color: AppColors.success),
                ),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email address'),
                validator: (value) => AppRepository.isValidEmail(value ?? '')
                    ? null
                    : 'Enter a valid email address.',
              ),
              const SizedBox(height: 20),
              GradientActionButton(
                onPressed: _isLoading ? null : _sendResetEmail,
                minimumHeight: 52,
                child: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primaryText,
                        ),
                      )
                    : const Text('Send reset link'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _sendResetEmail() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _error = null;
      _success = null;
    });
    try {
      await ref
          .read(appRepositoryProvider)
          .requestPasswordReset(_emailController.text);
      if (mounted) {
        setState(
          () => _success = 'Password reset email sent. Check your inbox.',
        );
      }
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _error = _authErrorMessage(error));
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Unable to send the reset email: $error');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({required this.onNavigateToLogin, super.key});

  final void Function(int index) onNavigateToLogin;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _acceptedTerms = false;
  bool _obscure = true;
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              const Text(
                'Create account',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryText,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Make your first eco move with Green Points',
                style: AppTextStyles.body,
              ),
              const SizedBox(height: 24),
              if (_error != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.errorSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Full name'),
                textCapitalization: TextCapitalization.words,
                validator: (value) => (value?.trim().isNotEmpty ?? false)
                    ? null
                    : 'Enter your name.',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email address'),
                keyboardType: TextInputType.emailAddress,
                validator: (value) => AppRepository.isValidEmail(value ?? '')
                    ? null
                    : 'Enter a valid email address.',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure ? Icons.visibility : Icons.visibility_off,
                    ),
                  ),
                ),
                validator: (value) => (value?.length ?? 0) >= 8
                    ? null
                    : 'Use at least 8 characters.',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _confirmController,
                obscureText: _obscure,
                decoration: const InputDecoration(
                  labelText: 'Confirm password',
                ),
                validator: (value) => value == _passwordController.text
                    ? null
                    : 'Passwords do not match.',
              ),
              const SizedBox(height: 18),
              CheckboxListTile(
                value: _acceptedTerms,
                onChanged: (value) =>
                    setState(() => _acceptedTerms = value ?? false),
                title: const Text('I agree to the terms and privacy policy.'),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: GradientActionButton(
                  onPressed: _isLoading
                      ? null
                      : () async {
                          if (!_formKey.currentState!.validate()) return;
                          if (!_acceptedTerms) {
                            setState(
                              () => _error =
                                  'Please accept the terms and privacy policy.',
                            );
                            return;
                          }
                          setState(() {
                            _isLoading = true;
                            _error = null;
                          });
                          try {
                            await ref
                                .read(appRepositoryProvider)
                                .registerUser(
                                  fullName: _nameController.text,
                                  email: _emailController.text,
                                  password: _passwordController.text,
                                );
                          } on FirebaseAuthException catch (error) {
                            if (mounted) {
                              setState(() => _error = _authErrorMessage(error));
                            }
                          } catch (error) {
                            if (mounted) {
                              setState(
                                () =>
                                    _error = 'Account creation failed: $error',
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _isLoading = false);
                          }
                        },
                  minimumHeight: 52,
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primaryText,
                          ),
                        )
                      : const Text('Create account'),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Already a member?'),
                  TextButton(
                    onPressed: () => widget.onNavigateToLogin(1),
                    child: const Text('Log in'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _authErrorMessage(FirebaseAuthException error) {
  return switch (error.code) {
    'invalid-email' => 'That email address is not valid.',
    'user-disabled' => 'This account has been disabled.',
    'user-not-found' ||
    'wrong-password' ||
    'invalid-credential' => 'Email or password is incorrect.',
    'email-already-in-use' => 'An account already exists for this email.',
    'weak-password' => 'Choose a stronger password (at least 8 characters).',
    'network-request-failed' =>
      'Network error. Check your connection and try again.',
    'too-many-requests' => 'Too many attempts. Wait a moment and try again.',
    _ => error.message ?? 'Authentication failed. Please try again.',
  };
}

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _selectedIndex = 0;

  final List<Widget> pages = const [
    HomeScreen(),
    ActivitiesScreen(),
    RewardsScreen(),
    ImpactScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.eco_rounded),
            label: 'Activities',
          ),
          NavigationDestination(
            icon: Icon(Icons.card_giftcard_rounded),
            label: 'Rewards',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_rounded),
            label: 'Impact',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(appRepositoryProvider);
    final user = repository.currentUser;
    if (user == null) {
      return const Center(child: Text('Please sign in.'));
    }
    final approvedCount = repository.submissions
        .where((submission) => submission.status.toLowerCase() == 'approved')
        .length;
    final pendingCount = repository.submissions
        .where((submission) => submission.status.toLowerCase() == 'pending')
        .length;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Good morning',
                        style: TextStyle(color: AppColors.mutedText),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.fullName.split(' ').first,
                        style: AppTextStyles.title,
                      ),
                    ],
                  ),
                ),
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundImage: user.photoUrl.isEmpty
                          ? null
                          : NetworkImage(user.photoUrl),
                      child: user.photoUrl.isEmpty
                          ? const Icon(Icons.person_rounded)
                          : null,
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(
                          color: AppColors.accentPink,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.notifications,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppGradients.primary,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.cardShadow,
                    blurRadius: 28,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Available Green Points',
                    style: TextStyle(color: AppColors.secondaryText),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${user.availablePoints}',
                    style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.emoji_events_rounded,
                        color: AppColors.accentPink,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Level ${user.level}',
                        style: const TextStyle(color: AppColors.primaryText),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _QuickMetricCard(
                    label: 'Activities approved',
                    value: '$approvedCount',
                    icon: Icons.local_fire_department_rounded,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickMetricCard(
                    label: 'In review',
                    value: '$pendingCount',
                    icon: Icons.hourglass_top_rounded,
                    color: AppColors.electricViolet,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            const Text('Featured activities', style: AppTextStyles.title),
            if (repository.usesSampleCatalog)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Sample catalogue items — not personal activity records.',
                  style: TextStyle(color: AppColors.mutedText),
                ),
              ),
            const SizedBox(height: 12),
            ...repository.activities
                .take(3)
                .map((activity) => _ActivityListTile(activity: activity)),
            const SizedBox(height: 28),
            const Text('Recommended rewards', style: AppTextStyles.title),
            const SizedBox(height: 12),
            SizedBox(
              height: 180,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: repository.rewards.length,
                itemBuilder: (context, index) {
                  final reward = repository.rewards[index];
                  return Container(
                    width: 170,
                    margin: const EdgeInsets.only(right: 14),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: AppGradients.reward,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.cardShadow,
                          blurRadius: 18,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reward.image,
                          style: const TextStyle(fontSize: 28),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          reward.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${reward.points} points',
                          style: const TextStyle(
                            color: AppColors.primaryText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: repository.usesSampleCatalog
                              ? null
                              : () => _redeemReward(context, ref, reward.id),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primaryText,
                          ),
                          child: const Text('Redeem'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _redeemReward(
  BuildContext context,
  WidgetRef ref,
  String rewardId,
) async {
  try {
    await ref.read(appRepositoryProvider).redeemReward(rewardId);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reward redeemed successfully.')),
      );
    }
  } on FirebaseFunctionsException catch (error) {
    if (context.mounted) {
      final message = switch (error.code) {
        'failed-precondition' => 'Not enough points or reward unavailable.',
        'unauthenticated' => 'Please sign in again to redeem a reward.',
        _ => error.message ?? 'Reward redemption failed.',
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Reward redemption failed: $error')),
      );
    }
  }
}

class _QuickMetricCard extends StatelessWidget {
  const _QuickMetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 14),
          Text(label, style: const TextStyle(color: AppColors.mutedText)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _ActivityListTile extends StatelessWidget {
  const _ActivityListTile({required this.activity});

  final AppActivity activity;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppColors.secondarySurface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(activity.icon, style: const TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  activity.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Chip(
                      label: Text(activity.category),
                      visualDensity: VisualDensity.compact,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${activity.points} pts',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ActivitiesScreen extends ConsumerStatefulWidget {
  const ActivitiesScreen({super.key});

  @override
  ConsumerState<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends ConsumerState<ActivitiesScreen> {
  String _query = '';
  String _category = 'All';

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(appRepositoryProvider);
    final categories = <String>[
      'All',
      ...repository.activities.map((activity) => activity.category).toSet(),
    ];
    final filtered = repository.activities.where((activity) {
      final matchesQuery =
          _query.isEmpty ||
          activity.title.toLowerCase().contains(_query.toLowerCase());
      final matchesCategory =
          _category == 'All' || activity.category == _category;
      return matchesQuery && matchesCategory;
    }).toList();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Discover eco activities', style: AppTextStyles.title),
            if (repository.usesSampleCatalog)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Sample catalogue. Add activity documents in Firestore to publish your catalogue.',
                  style: TextStyle(color: AppColors.mutedText),
                ),
              ),
            const SizedBox(height: 14),
            TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: 'Search activities',
                filled: true,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 42,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                itemBuilder: (context, index) {
                  final category = categories[index];
                  final selected = _category == category;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(category),
                      selected: selected,
                      onSelected: (_) => setState(() => _category = category),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            Expanded(
              child: ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final activity = filtered[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppColors.secondarySurface,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Text(
                                  activity.icon,
                                  style: const TextStyle(fontSize: 24),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    activity.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    activity.category,
                                    style: const TextStyle(
                                      color: AppColors.mutedText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(activity.description, style: AppTextStyles.body),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${activity.points} pts',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.accentPink,
                              ),
                            ),
                            Text(
                              activity.timeEstimate,
                              style: const TextStyle(
                                color: AppColors.mutedText,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: GradientActionButton(
                            onPressed: () => _openDetails(context, activity),
                            minimumHeight: 44,
                            gradient: AppGradients.secondary,
                            child: const Text('View details'),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openDetails(BuildContext context, AppActivity activity) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            AuthRequired(child: ActivityDetailsScreen(activity: activity)),
      ),
    );
  }
}

class AuthRequired extends ConsumerWidget {
  const AuthRequired({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(appRepositoryProvider);
    if (repository.currentUser == null) return const AuthScreen();
    return child;
  }
}

class ActivityDetailsScreen extends ConsumerStatefulWidget {
  const ActivityDetailsScreen({required this.activity, super.key});

  final AppActivity activity;

  @override
  ConsumerState<ActivityDetailsScreen> createState() =>
      _ActivityDetailsScreenState();
}

class _ActivityDetailsScreenState extends ConsumerState<ActivityDetailsScreen> {
  final _descriptionController = TextEditingController();
  final _dateController = TextEditingController(
    text: DateTime.now().toIso8601String().substring(0, 10),
  );
  final _imagePicker = ImagePicker();
  XFile? _evidenceFile;
  Uint8List? _evidenceBytes;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _descriptionController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.activity.title)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.activity.title, style: AppTextStyles.title),
                    const SizedBox(height: 10),
                    Text(
                      widget.activity.description,
                      style: AppTextStyles.body,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Points: ${widget.activity.points}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.accentPink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Verification: ${widget.activity.verification}',
                      style: AppTextStyles.body,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Self-reporting: ${widget.activity.isSelfReportAllowed ? 'Allowed' : 'Requires verification'}',
                      style: AppTextStyles.body,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text('Submit activity', style: AppTextStyles.title),
              const SizedBox(height: 14),
              TextField(
                controller: _dateController,
                decoration: const InputDecoration(labelText: 'Date'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'What did you do?',
                ),
              ),
              const SizedBox(height: 14),
              if (_evidenceBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Image.memory(
                    _evidenceBytes!,
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isSubmitting
                          ? null
                          : () => _pickEvidence(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_rounded),
                      label: const Text('Camera'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isSubmitting
                          ? null
                          : () => _pickEvidence(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_rounded),
                      label: const Text('Gallery'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: GradientActionButton(
                  onPressed: _isSubmitting
                      ? null
                      : () async {
                          if (_descriptionController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please describe the activity.'),
                              ),
                            );
                            return;
                          }
                          setState(() => _isSubmitting = true);
                          try {
                            await ref
                                .read(appRepositoryProvider)
                                .submitActivity(
                                  activityId: widget.activity.id,
                                  description: _descriptionController.text,
                                  date: _dateController.text,
                                  evidence: _evidenceFile,
                                );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Submission saved for review.'),
                              ),
                            );
                            Navigator.of(context).pop();
                          } catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Could not submit activity: $error',
                                  ),
                                ),
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _isSubmitting = false);
                          }
                        },
                  minimumHeight: 52,
                  gradient: AppGradients.secondary,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Submit for verification'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickEvidence(ImageSource source) async {
    try {
      final file = await _imagePicker.pickImage(source: source);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _evidenceFile = file;
        _evidenceBytes = bytes;
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not select evidence image: $error')),
        );
      }
    }
  }
}

class RewardsScreen extends ConsumerWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(appRepositoryProvider);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Rewards marketplace', style: AppTextStyles.title),
            if (repository.usesSampleCatalog)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Sample catalogue only. Redeemable rewards must be configured in Firestore.',
                  style: TextStyle(color: AppColors.mutedText),
                ),
              ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: repository.rewards.length,
                itemBuilder: (context, index) {
                  final reward = repository.rewards[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: AppGradients.reward,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.cardShadow,
                          blurRadius: 18,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 62,
                          height: 62,
                          decoration: BoxDecoration(
                            color: AppColors.midnight.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Center(
                            child: Text(
                              reward.image,
                              style: const TextStyle(fontSize: 28),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                reward.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryText,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                reward.description,
                                style: AppTextStyles.body.copyWith(
                                  color: AppColors.primaryText.withValues(
                                    alpha: 0.88,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${reward.points} points • ${reward.stock} left',
                                style: const TextStyle(
                                  color: AppColors.primaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GradientActionButton(
                          onPressed: repository.usesSampleCatalog
                              ? null
                              : () => _redeemReward(context, ref, reward.id),
                          minimumHeight: 40,
                          width: 88,
                          gradient: AppGradients.secondary,
                          child: const Text('Redeem'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ImpactScreen extends ConsumerWidget {
  const ImpactScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final approved = ref
        .watch(appRepositoryProvider)
        .submissions
        .where((submission) => submission.status.toLowerCase() == 'approved')
        .toList();
    final wasteKg =
        approved
            .where((submission) => submission.activityId == 'recycle-plastic')
            .length *
        0.5;
    final trees = approved
        .where((submission) => submission.activityId == 'tree-plant')
        .length;
    final waterLitres =
        approved
            .where((submission) => submission.activityId == 'water-saving')
            .length *
        10;
    final energyKwh =
        approved
            .where((submission) => submission.activityId == 'energy-saving')
            .length *
        1;
    final today = DateTime.now();
    final data = List.generate(7, (index) {
      final day = DateTime(
        today.year,
        today.month,
        today.day,
      ).subtract(Duration(days: 6 - index));
      final count = approved.where((submission) {
        final date = submission.date;
        return date.year == day.year &&
            date.month == day.month &&
            date.day == day.day;
      }).length;
      return ImpactPoint(
        label: const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][day.weekday - 1],
        value: count.toDouble(),
      );
    });

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('My impact', style: AppTextStyles.title),
            const SizedBox(height: 6),
            const Text(
              'Only approved activities from your account are included.',
              style: TextStyle(color: AppColors.mutedText),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _ImpactStatCard(
                    label: 'Waste saved',
                    value: '${wasteKg.toStringAsFixed(1)} kg',
                    icon: '♻️',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ImpactStatCard(
                    label: 'Trees planted',
                    value: '$trees',
                    icon: '🌳',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _ImpactStatCard(
                    label: 'Water',
                    value: '$waterLitres L',
                    icon: '💧',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ImpactStatCard(
                    label: 'Energy',
                    value: '$energyKwh kWh',
                    icon: '⚡',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(20),
              ),
              child: SizedBox(
                height: 220,
                child: BarChart(
                  BarChartData(
                    titlesData: FlTitlesData(
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            final label = data[value.toInt()].label;
                            return Text(
                              label,
                              style: const TextStyle(fontSize: 10),
                            );
                          },
                          reservedSize: 22,
                        ),
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    barGroups: data.asMap().entries.map((entry) {
                      final index = entry.key;
                      final item = entry.value;
                      return BarChartGroupData(
                        x: index,
                        barRods: [
                          BarChartRodData(
                            toY: item.value,
                            color: AppColors.primary,
                            width: 14,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(8),
                              topRight: Radius.circular(8),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Estimated assumptions: each approved recycling submission = 0.5 kg diverted; tree planting = 1 tree; water-saving = 10 L; energy-saving = 1 kWh. Adjust these factors to match your verified methodology.',
              style: TextStyle(color: AppColors.mutedText),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImpactStatCard extends StatelessWidget {
  const _ImpactStatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final String icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(label, style: const TextStyle(color: AppColors.mutedText)),
            ],
          ),
        ],
      ),
    );
  }
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(appRepositoryProvider);
    final user = repository.currentUser;
    if (user == null) {
      return const Center(child: Text('User not available'));
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            CircleAvatar(
              radius: 42,
              backgroundImage: user.photoUrl.isEmpty
                  ? null
                  : NetworkImage(user.photoUrl),
              child: user.photoUrl.isEmpty
                  ? const Icon(Icons.person_rounded, size: 42)
                  : null,
            ),
            const SizedBox(height: 12),
            Text(user.fullName, style: AppTextStyles.title),
            Text(
              user.email,
              style: const TextStyle(color: AppColors.mutedText),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              children: [
                _Pill(label: 'Level ${user.level}'),
                _Pill(label: '${user.availablePoints} pts'),
                _Pill(label: '${user.achievements.length} badges'),
              ],
            ),
            const SizedBox(height: 22),
            ListTile(
              leading: const Icon(Icons.history_rounded),
              title: const Text('My activity history'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      const AuthRequired(child: ActivityHistoryScreen()),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.redeem_rounded),
              title: const Text('Reward redemption history'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      const AuthRequired(child: RedemptionHistoryScreen()),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.wallet_rounded),
              title: const Text('Wallet'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AuthRequired(child: WalletScreen()),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.notifications_rounded),
              title: const Text('Notifications'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      const AuthRequired(child: NotificationsScreen()),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.emoji_events_rounded),
              title: const Text('Achievements'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      const AuthRequired(child: AchievementsScreen()),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.leaderboard_rounded),
              title: const Text('Leaderboard'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      const AuthRequired(child: LeaderboardScreen()),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.settings_rounded),
              title: const Text('Settings'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AuthRequired(child: SettingsScreen()),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.logout_rounded, color: AppColors.error),
              title: const Text(
                'Logout',
                style: TextStyle(color: AppColors.error),
              ),
              onTap: () async {
                try {
                  await ref.read(appRepositoryProvider).signOut();
                } catch (error) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Could not sign out: $error')),
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class ActivityHistoryScreen extends ConsumerWidget {
  const ActivityHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final submissions = ref.watch(appRepositoryProvider).submissions;
    return Scaffold(
      appBar: AppBar(title: const Text('My activity history')),
      body: submissions.isEmpty
          ? const Center(
              child: Text('You have not submitted any activities yet.'),
            )
          : ListView.builder(
              itemCount: submissions.length,
              itemBuilder: (context, index) {
                final submission = submissions[index];
                return ListTile(
                  leading: const Icon(
                    Icons.eco_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(submission.activityTitle),
                  subtitle: Text(
                    '${submission.date.toLocal().toString().substring(0, 10)} • ${submission.status}\n${submission.description}',
                  ),
                  isThreeLine: true,
                );
              },
            ),
    );
  }
}

class RedemptionHistoryScreen extends ConsumerWidget {
  const RedemptionHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final redemptions = ref.watch(appRepositoryProvider).redemptions;
    return Scaffold(
      appBar: AppBar(title: const Text('Reward history')),
      body: redemptions.isEmpty
          ? const Center(child: Text('You have not redeemed any rewards yet.'))
          : ListView.builder(
              itemCount: redemptions.length,
              itemBuilder: (context, index) {
                final redemption = redemptions[index];
                return ListTile(
                  leading: const Icon(
                    Icons.card_giftcard_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(redemption.rewardName),
                  subtitle: Text(
                    '${redemption.date.toLocal().toString().substring(0, 10)} • ${redemption.status}',
                  ),
                  trailing: Text('${redemption.points} pts'),
                );
              },
            ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.secondarySurface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(appRepositoryProvider);
    final user = repository.currentUser!;
    return Scaffold(
      appBar: AppBar(title: const Text('Wallet')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppGradients.wallet,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Available points',
                    style: TextStyle(color: AppColors.secondaryText),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${user.availablePoints}',
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Lifetime earned: ${user.lifetimePoints}',
                    style: const TextStyle(color: AppColors.secondaryText),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Expanded(
              child: repository.transactions.isEmpty
                  ? const Center(child: Text('No points transactions yet.'))
                  : ListView.builder(
                      itemCount: repository.transactions.length,
                      itemBuilder: (context, index) {
                        final txn = repository.transactions[index];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: txn.amount >= 0
                                ? AppColors.secondarySurface
                                : AppColors.errorSurface,
                            child: Text(
                              txn.amount >= 0 ? '+' : '-',
                              style: TextStyle(
                                color: txn.amount >= 0
                                    ? AppColors.success
                                    : AppColors.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          title: Text(txn.details),
                          subtitle: Text('${txn.type} • ${txn.status}'),
                          trailing: Text(
                            '${txn.amount}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(appRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: repository.notifications.isEmpty
          ? const Center(child: Text('No notifications yet.'))
          : ListView.builder(
              itemCount: repository.notifications.length,
              itemBuilder: (context, index) {
                final note = repository.notifications[index];
                return ListTile(
                  leading: Icon(
                    note.isRead
                        ? Icons.mark_email_read_rounded
                        : Icons.notifications_active_rounded,
                    color: AppColors.accentPink,
                  ),
                  title: Text(note.title),
                  subtitle: Text(note.message),
                  trailing: Text(note.time),
                );
              },
            ),
    );
  }
}

class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(appRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Achievements')),
      body: repository.achievements.isEmpty
          ? const Center(child: Text('No achievements earned yet.'))
          : ListView.builder(
              itemCount: repository.achievements.length,
              itemBuilder: (context, index) {
                final achievement = repository.achievements[index];
                final progress = achievement.goal == 0
                    ? 1.0
                    : achievement.progress / achievement.goal;
                return Card(
                  child: ListTile(
                    leading: Icon(
                      achievement.isUnlocked
                          ? Icons.emoji_events_rounded
                          : Icons.lock_rounded,
                      color: AppColors.primary,
                    ),
                    title: Text(achievement.title),
                    subtitle: Text(
                      '${achievement.progress}/${achievement.goal} • ${achievement.description}',
                    ),
                    trailing: Text(
                      achievement.isUnlocked
                          ? 'Unlocked'
                          : '${(progress * 100).round()}%',
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(appRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Leaderboard')),
      body: repository.leaderboard.isEmpty
          ? const Center(child: Text('The leaderboard is not available yet.'))
          : ListView.builder(
              itemCount: repository.leaderboard.length,
              itemBuilder: (context, index) {
                final person = repository.leaderboard[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: person.rank == 1
                        ? AppColors.accentPink
                        : person.rank == 2
                        ? AppColors.electricViolet
                        : AppColors.card,
                    foregroundColor: AppColors.primaryText,
                    child: Text(person.avatar),
                  ),
                  title: Text(person.name),
                  subtitle: Text('Rank #${person.rank}'),
                  trailing: Text(
                    '${person.points} pts',
                    style: const TextStyle(
                      color: AppColors.accentPink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: const [
          ListTile(
            leading: Icon(Icons.notifications_rounded),
            title: Text('Notification preferences'),
          ),
          ListTile(
            leading: Icon(Icons.privacy_tip_rounded),
            title: Text('Privacy'),
          ),
          ListTile(
            leading: Icon(Icons.help_center_rounded),
            title: Text('Help and FAQ'),
          ),
          ListTile(
            leading: Icon(Icons.info_rounded),
            title: Text('App information'),
          ),
        ],
      ),
    );
  }
}
