import 'package:flutter/material.dart';

import 'login_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();

  int _currentPage = 0;

  final List<Map<String, dynamic>> _pages = [
    {
      'icon': Icons.menu_book_rounded,
      'title': 'Learn Something\nNew',
      'headline': 'Learn',
      'description':
          'Discover skills from students and people who are happy to share what they know.',
      'gradient': SkillXColors.gradientBluePurple,
      'emoji': '📚',
    },
    {
      'icon': Icons.swap_horiz_rounded,
      'title': 'Exchange Your\nSkills',
      'headline': 'Share',
      'description':
          'Teach what you know and learn what you need. Turn your skills into meaningful exchanges.',
      'gradient': SkillXColors.gradientOrangePink,
      'emoji': '⚡',
    },
    {
      'icon': Icons.people_alt_rounded,
      'title': 'Connect &\nGrow Together',
      'headline': 'Grow',
      'description':
          'Find the right people, build connections and grow your skills together.',
      'gradient': SkillXColors.gradientGreenCyan,
      'emoji': '🚀',
    },
  ];

  List<Color> get _currentGradient =>
      _pages[_currentPage]['gradient'] as List<Color>;

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: SkillXAnim.smooth,
      );
    } else {
      _goToLogin();
    }
  }

  void _skip() {
    _goToLogin();
  }

  void _goToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const LoginScreen(),
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gradient = _currentGradient;
    final accent = gradient.first;

    return Scaffold(
      backgroundColor: SkillXColors.background,
      body: Stack(
        children: [
          // Soft brand wash matching the current page accent
          AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            child: Stack(
              children: [
                Positioned(
                  top: -70,
                  left: -80,
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.10),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Positioned(
                  top: 160,
                  right: -100,
                  child: Container(
                    width: 230,
                    height: 230,
                    decoration: BoxDecoration(
                      color: gradient.last.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Positioned(
                  bottom: -90,
                  left: -60,
                  child: Container(
                    width: 210,
                    height: 210,
                    decoration: BoxDecoration(
                      color: SkillXColors.pink.withValues(alpha: 0.06),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // --------------------------------------------------
                // TOP BAR
                // --------------------------------------------------

                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 10, 18, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // SkillX brand
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              gradient: SkillXColors.brandLinear(),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: SkillXColors.blue.withValues(alpha: 0.3),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.swap_horiz_rounded,
                              size: 20,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'SkillX',
                            style: SkillXTypography.brandSmall,
                          ),
                        ],
                      ),

                      SkillXTextButton(
                        label: 'Skip',
                        onPressed: _skip,
                        color: SkillXColors.textSecondary,
                      ),
                    ],
                  ),
                ),

                // --------------------------------------------------
                // PAGES
                // --------------------------------------------------

                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _pages.length,
                    onPageChanged: (index) {
                      setState(() {
                        _currentPage = index;
                      });
                    },
                    itemBuilder: (context, index) {
                      final page = _pages[index];
                      final g = page['gradient'] as List<Color>;

                      return SingleChildScrollView(
                        child: Padding(
                        padding: const EdgeInsets.fromLTRB(28, 12, 28, 10),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // --------------------------------------
                            // ILLUSTRATION CARD (animated)
                            // --------------------------------------

                            // Keyed so it animates on each page change.
                            PopIn(
                              child: Container(
                                width: 260,
                                height: 260,
                                decoration: BoxDecoration(
                                  color: SkillXColors.surface,
                                  borderRadius: BorderRadius.circular(46),
                                  border: Border.all(
                                    color: SkillXColors.border.withValues(alpha: 0.7),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: g.first.withValues(alpha: 0.10),
                                      blurRadius: 32,
                                      offset: const Offset(0, 16),
                                    ),
                                  ],
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Soft inner gradient bubble
                                    Container(
                                      width: 180,
                                      height: 180,
                                      decoration: BoxDecoration(
                                        gradient: SkillXColors.linear(g),
                                        borderRadius:
                                            BorderRadius.circular(60),
                                      ),
                                    ),
                                    // Ring decorations
                                    Positioned(
                                      top: 28,
                                      right: 42,
                                      child: Container(
                                        width: 22,
                                        height: 22,
                                        decoration: BoxDecoration(
                                          color: SkillXColors.yellow.withValues(alpha: 0.9),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      bottom: 40,
                                      left: 36,
                                      child: Container(
                                        width: 16,
                                        height: 16,
                                        decoration: BoxDecoration(
                                          color: SkillXColors.cyan.withValues(alpha: 0.7),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 52,
                                      left: 40,
                                      child: Container(
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.85),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                    // Main icon
                                    Container(
                                      width: 118,
                                      height: 118,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(36),
                                        boxShadow: [
                                          BoxShadow(
                                            color: g.first.withValues(alpha: 0.35),
                                            blurRadius: 22,
                                            offset: const Offset(0, 10),
                                          ),
                                        ],
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.all(6),
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(30),
                                          child: Container(
                                            color: g.first,
                                            child: Icon(
                                              page['icon'],
                                              size: 58,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 34),

                            // --------------------------------------
                            // ADVANCE KEYWORD (animated word)
                            // --------------------------------------

                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 380),
                              transitionBuilder: (child, anim) =>
                                  FadeTransition(
                                opacity: anim,
                                child: ScaleTransition(
                                  scale: anim,
                                  child: child,
                                ),
                              ),
                              child: Text(
                                page['headline'],
                                key: ValueKey(page['headline']),
                                style: TextStyle(
                                  fontFamily: SkillXFonts.display,
                                  fontSize: 40,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1.2,
                                  color: g.first,
                                ),
                              ),
                            ),

                            const SizedBox(height: 6),

                            // --------------------------------------
                            // TITLE + DESCRIPTION (animated)
                            // --------------------------------------

                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 380),
                              transitionBuilder: (child, anim) =>
                                  FadeTransition(
                                opacity: anim,
                                child: SlideTransition(
                                  position:
                                      Tween<Offset>(
                                        begin: const Offset(0, 0.2),
                                        end: Offset.zero,
                                      ).animate(anim),
                                  child: child,
                                ),
                              ),
                              child: Column(
                                key: ValueKey<int>(index),
                                children: [
                                  Text(
                                    page['title'].replaceFirst('\n', ' '),
                                    textAlign: TextAlign.center,
                                    style: SkillXTypography.headlineLarge.copyWith(
                                      fontSize: 25,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8),
                                    child: Text(
                                      page['description'],
                                      textAlign: TextAlign.center,
                                      style: SkillXTypography.bodyMedium.copyWith(
                                        color: SkillXColors.textSecondary,
                                        fontSize: 15,
                                        height: 1.55,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        ),
                      );
                    },
                  ),
                ),

                // --------------------------------------------------
                // PAGE INDICATORS
                // --------------------------------------------------

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _pages.length,
                    (index) {
                      final selected = index == _currentPage;

                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        curve: SkillXAnim.pop,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: selected ? 30 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          gradient: selected
                              ? SkillXColors.linear(gradient)
                              : null,
                          color: selected
                              ? null
                              : SkillXColors.borderStrong,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 26),

                // --------------------------------------------------
                // CONTINUE BUTTON (gradient, animated)
                // --------------------------------------------------

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: SkillXButton(
                    onPressed: _nextPage,
                    type: SkillXButtonType.gradient,
                    gradient: gradient,
                    height: 56,
                    radius: 18,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _currentPage == _pages.length - 1
                              ? 'Get Started'
                              : 'Continue',
                          style: SkillXTypography.labelLarge.copyWith(
                            color: Colors.white,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(width: 9),
                        AnimatedSwitcher(
                          duration: SkillXAnim.quick,
                          child: Icon(
                            _currentPage == _pages.length - 1
                                ? Icons.rocket_launch_rounded
                                : Icons.arrow_forward_rounded,
                            key: ValueKey(_currentPage == _pages.length - 1),
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // --------------------------------------------------
                // BACK BUTTON
                // --------------------------------------------------

                SizedBox(
                  height: 46,
                  child: _currentPage > 0
                      ? SkillXTextButton(
                          label: 'Back',
                          color: SkillXColors.textSecondary,
                          onPressed: () {
                            _pageController.previousPage(
                              duration: const Duration(milliseconds: 320),
                              curve: SkillXAnim.smooth,
                            );
                          },
                        )
                      : const SizedBox(),
                ),

                const SizedBox(height: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }
}