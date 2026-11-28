import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'admin_dashboard_screen.dart';
import 'create_profile_screen.dart';
import 'database/session_service.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const String _adminEmail = 'admin@skillx.com';
  static const Duration _minimumHold = Duration(seconds: 10);

  late final AnimationController _entrance;
  late final AnimationController _float;
  late final AnimationController _pulse;
  late final AnimationController _progress;
  late final AnimationController _background;

  late final Animation<double> _fadeIn;
  late final Animation<double> _scaleIn;
  late final Animation<double> _markFade;
  late final Animation<double> _textSlide;
  late final Animation<double> _tagFade;

  Timer? _messageTimer;

  int _loadingStep = 0;

  final List<String> _loadingMessages = [
    'Initializing SkillX...',
    'Preparing your community...',
    'Connecting your skills...',
    'Finding your experience...',
    'Almost ready...',
    'Welcome to SkillX!',
  ];

  @override
  void initState() {
    super.initState();

    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _float = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();

    _progress = AnimationController(
      vsync: this,
      duration: _minimumHold,
    )..forward();

    _background = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);

    _fadeIn = CurvedAnimation(
      parent: _entrance,
      curve: const Interval(
        0.05,
        0.5,
        curve: Curves.easeOut,
      ),
    );

    _markFade = CurvedAnimation(
      parent: _entrance,
      curve: const Interval(
        0.1,
        0.55,
        curve: Curves.easeOut,
      ),
    );

    _scaleIn = Tween<double>(
      begin: 0.65,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _entrance,
        curve: const Interval(
          0.1,
          0.6,
          curve: Curves.easeOutBack,
        ),
      ),
    );

    _textSlide = Tween<double>(
      begin: 30.0,
      end: 0.0,
    ).animate(
      CurvedAnimation(
        parent: _entrance,
        curve: const Interval(
          0.35,
          0.7,
          curve: Curves.easeOutCubic,
        ),
      ),
    );

    _tagFade = CurvedAnimation(
      parent: _entrance,
      curve: const Interval(
        0.55,
        0.85,
        curve: Curves.easeOut,
      ),
    );

    _entrance.forward();

    _startLoadingMessages();
    _start();
  }

  void _startLoadingMessages() {
    _messageTimer = Timer.periodic(
      const Duration(milliseconds: 1800),
      (timer) {
        if (!mounted) return;

        if (_loadingStep < _loadingMessages.length - 1) {
          setState(() {
            _loadingStep++;
          });
        } else {
          timer.cancel();
        }
      },
    );
  }

  Future<void> _start() async {
    final Stopwatch stopwatch = Stopwatch()..start();

    final Widget destination = await _resolveDestination();

    final int elapsed = stopwatch.elapsedMilliseconds;
    final int remaining =
        _minimumHold.inMilliseconds - elapsed;

    if (remaining > 0) {
      await Future.delayed(
        Duration(milliseconds: remaining),
      );
    }

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => destination,
      ),
    );
  }

  Future<Widget> _resolveDestination() async {
    final SupabaseClient client = Supabase.instance.client;

    final session = client.auth.currentSession;

    if (session == null) {
      return const OnboardingScreen();
    }

    try {
      final user = session.user;

      final profile = await client
          .from('profiles')
          .select('id, full_name, email')
          .eq('id', user.id)
          .maybeSingle();

      final String? roleValue =
          user.userMetadata?['role']?.toString();

      final bool isAdmin =
          (user.email?.toLowerCase() == _adminEmail) ||
              roleValue?.toLowerCase() == 'admin';

      if (isAdmin) {
        SessionService.startSession(
          userId: user.id,
          userName:
              profile?['full_name']?.toString() ??
                  (user.userMetadata?['full_name']?.toString() ??
                      'Administrator'),
          userEmail: user.email ?? '',
          userRole: 'admin',
        );
      }

      if (isAdmin) {
        return const AdminDashboardScreen();
      }

      if (profile != null) {
        return const HomeScreen();
      }

      return const CreateProfileScreen();
    } catch (error) {
      debugPrint(
        'Splash route resolution failed: $error',
      );

      return const OnboardingScreen();
    }
  }

  @override
  void dispose() {
    _messageTimer?.cancel();

    _entrance.dispose();
    _float.dispose();
    _pulse.dispose();
    _progress.dispose();
    _background.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IMPORTANT:
      // Prevent the Scaffold from exposing any default/white area.
      backgroundColor: const Color(0xFF7C3AED),

      body: SizedBox.expand(
        child: AnimatedBuilder(
          animation: _background,
          builder: (context, child) {
            final double t = _background.value;

            return Container(
              width: double.infinity,
              height: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: const [
                    Color(0xFF2563EB),
                    Color(0xFF4F46E5),
                    Color(0xFF7C3AED),
                    Color(0xFFEC4899),
                    Color(0xFFF97316),
                  ],
                  begin: Alignment(
                    -1.0 + (t * 0.5),
                    -1.0,
                  ),
                  end: Alignment(
                    1.0 - (t * 0.5),
                    1.0,
                  ),
                ),
              ),
              child: child,
            );
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              // ====================================================
              // LARGE COLORFUL BACKGROUND ORBS
              // ====================================================

              Positioned(
                top: -120,
                right: -80,
                child: _colorOrb(
                  size: 300,
                  color: const Color(0xFF06B6D4),
                  opacity: 0.32,
                ),
              ),

              Positioned(
                top: 90,
                left: -100,
                child: _colorOrb(
                  size: 260,
                  color: const Color(0xFFFACC15),
                  opacity: 0.20,
                ),
              ),

              Positioned(
                bottom: -150,
                left: -100,
                child: _colorOrb(
                  size: 350,
                  color: const Color(0xFFEC4899),
                  opacity: 0.32,
                ),
              ),

              Positioned(
                bottom: 170,
                right: -60,
                child: _colorOrb(
                  size: 190,
                  color: const Color(0xFF22C55E),
                  opacity: 0.22,
                ),
              ),

              Positioned(
                top: 80,
                left: 100,
                child: _colorOrb(
                  size: 70,
                  color: Colors.white,
                  opacity: 0.10,
                ),
              ),

              Positioned(
                bottom: 120,
                right: 80,
                child: _colorOrb(
                  size: 90,
                  color: Colors.white,
                  opacity: 0.08,
                ),
              ),

              // ====================================================
              // MAIN CONTENT
              // ====================================================

              SafeArea(
                child: Column(
                  children: [
                    const Spacer(flex: 3),

                    // =================================================
                    // LOGO
                    // =================================================

                    SizedBox(
                      width: 270,
                      height: 270,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Outer pulse
                          AnimatedBuilder(
                            animation: _pulse,
                            builder: (context, child) {
                              final double t = _pulse.value;

                              return Container(
                                width: 155 + (90 * t),
                                height: 155 + (90 * t),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withValues(
                                      alpha: 0.42 - (0.38 * t),
                                    ),
                                    width: 2.5,
                                  ),
                                ),
                              );
                            },
                          ),

                          // Inner pulse
                          AnimatedBuilder(
                            animation: _pulse,
                            builder: (context, child) {
                              final double t =
                                  (_pulse.value + 0.5) % 1.0;

                              return Container(
                                width: 185 + (50 * t),
                                height: 185 + (50 * t),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withValues(
                                      alpha: 0.18 - (0.12 * t),
                                    ),
                                    width: 1.5,
                                  ),
                                ),
                              );
                            },
                          ),

                          // Floating logo
                          AnimatedBuilder(
                            animation: _float,
                            builder: (context, child) {
                              return Transform.translate(
                                offset: Offset(
                                  0,
                                  (_float.value - 0.5) * 16,
                                ),
                                child: child,
                              );
                            },
                            child: AnimatedBuilder(
                              animation: _entrance,
                              builder: (context, child) {
                                return Opacity(
                                  opacity: _markFade.value,
                                  child: Transform.scale(
                                    scale: _scaleIn.value,
                                    child: child,
                                  ),
                                );
                              },
                              child: Container(
                                width: 132,
                                height: 132,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius:
                                      BorderRadius.circular(42),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.28,
                                      ),
                                      blurRadius: 40,
                                      offset: const Offset(0, 20),
                                    ),
                                  ],
                                ),
                                child: ShaderMask(
                                  shaderCallback: (bounds) =>
                                      SkillXColors.linear(
                                    SkillXColors
                                        .gradientPurplePink,
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ).createShader(bounds),
                                  blendMode: BlendMode.srcIn,
                                  child: const Icon(
                                    Icons.swap_horiz_rounded,
                                    color: Colors.white,
                                    size: 70,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // =================================================
                    // BRAND
                    // =================================================

                    AnimatedBuilder(
                      animation: _entrance,
                      builder: (context, child) {
                        return Opacity(
                          opacity: _fadeIn.value,
                          child: Transform.translate(
                            offset: Offset(
                              0,
                              _textSlide.value,
                            ),
                            child: child,
                          ),
                        );
                      },
                      child: const Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'Skill',
                            ),
                            TextSpan(
                              text: 'X',
                              style: TextStyle(
                                color: Color(0xFFFACC15),
                                shadows: [
                                  Shadow(
                                    color: Color(0xAAFACC15),
                                    blurRadius: 18,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: SkillXFonts.display,
                          fontSize: 50,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              color: Colors.black26,
                              blurRadius: 12,
                              offset: Offset(0, 5),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // =================================================
                    // TAGLINE
                    // =================================================

                    AnimatedBuilder(
                      animation: _entrance,
                      builder: (context, child) {
                        return Opacity(
                          opacity: _tagFade.value,
                          child: child,
                        );
                      },
                      child: Text(
                        'Learn. Share. Grow.',
                        textAlign: TextAlign.center,
                        style:
                            SkillXTypography.bodyLarge.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),

                    const SizedBox(height: 7),

                    AnimatedBuilder(
                      animation: _entrance,
                      builder: (context, child) {
                        return Opacity(
                          opacity: _tagFade.value,
                          child: child,
                        );
                      },
                      child: Text(
                        'A brighter way to exchange skills',
                        textAlign: TextAlign.center,
                        style:
                            SkillXTypography.bodySmall.copyWith(
                          color: Colors.white.withValues(
                            alpha: 0.90,
                          ),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // =================================================
                    // COMMUNITY PILL
                    // =================================================

                    AnimatedBuilder(
                      animation: _entrance,
                      builder: (context, child) {
                        return Opacity(
                          opacity: _tagFade.value,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(
                                alpha: 0.14,
                              ),
                              borderRadius:
                                  BorderRadius.circular(30),
                              border: Border.all(
                                color: Colors.white.withValues(
                                  alpha: 0.30,
                                ),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 17,
                                  color: Color(0xFFFACC15),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'SKILL EXCHANGE COMMUNITY',
                                  style: TextStyle(
                                    fontFamily:
                                        SkillXFonts.body,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.3,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                    const Spacer(flex: 3),

                    // =================================================
                    // LOADING
                    // =================================================

                    AnimatedBuilder(
                      animation: _progress,
                      builder: (context, child) {
                        final double progress =
                            _progress.value;

                        final int percentage =
                            (progress * 100).round();

                        return Column(
                          children: [
                            Text(
                              '$percentage%',
                              style: const TextStyle(
                                fontFamily:
                                    SkillXFonts.display,
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),

                            const SizedBox(height: 9),

                            // FULL-WIDTH PROGRESS BAR
                            Container(
                              width: 230,
                              height: 8,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(
                                  alpha: 0.20,
                                ),
                                borderRadius:
                                    BorderRadius.circular(20),
                              ),
                              child: ClipRRect(
                                borderRadius:
                                    BorderRadius.circular(20),
                                child: Align(
                                  alignment:
                                      Alignment.centerLeft,
                                  child: FractionallySizedBox(
                                    widthFactor: progress,
                                    child: Container(
                                      decoration:
                                          const BoxDecoration(
                                        gradient:
                                            LinearGradient(
                                          colors: [
                                            Color(0xFFFACC15),
                                            Color(0xFFFF8A00),
                                            Color(0xFFFF4D8D),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 14),

                            // LOADING MESSAGE
                            AnimatedSwitcher(
                              duration: const Duration(
                                milliseconds: 350,
                              ),
                              transitionBuilder:
                                  (child, animation) {
                                return FadeTransition(
                                  opacity: animation,
                                  child: SlideTransition(
                                    position:
                                        Tween<Offset>(
                                      begin:
                                          const Offset(0, 0.25),
                                      end: Offset.zero,
                                    ).animate(animation),
                                    child: child,
                                  ),
                                );
                              },
                              child: Text(
                                _loadingMessages[
                                    _loadingStep],
                                key: ValueKey(_loadingStep),
                                textAlign: TextAlign.center,
                                style: SkillXTypography
                                    .bodySmall
                                    .copyWith(
                                  color: Colors.white
                                      .withValues(
                                    alpha: 0.94,
                                  ),
                                  fontSize: 12.5,
                                  fontWeight:
                                      FontWeight.w600,
                                ),
                              ),
                            ),

                            const SizedBox(height: 8),

                            const _AnimatedDots(),
                          ],
                        );
                      },
                    ),

                    const SizedBox(height: 42),

                    const Spacer(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _colorOrb({
    required double size,
    required Color color,
    required double opacity,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: opacity),
      ),
    );
  }
}

// ================================================================
// ANIMATED DOTS
// ================================================================

class _AnimatedDots extends StatefulWidget {
  const _AnimatedDots();

  @override
  State<_AnimatedDots> createState() => _AnimatedDotsState();
}

class _AnimatedDotsState extends State<_AnimatedDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(
            3,
            (index) {
              final double phase =
                  (_controller.value + (index * 0.2)) % 1.0;

              final double scale =
                  0.65 +
                  (0.35 *
                      (1 - (phase - 0.5).abs() * 2));

              return Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 3),
                child: Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFACC15),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}