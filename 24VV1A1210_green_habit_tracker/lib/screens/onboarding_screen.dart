import 'package:flutter/material.dart';
import '../repositories/user_repository.dart';
import '../theme/app_colors.dart';
import 'auth_screen.dart';

/// Professional multi-slide onboarding with illustrations and feature highlights
class OnboardingScreen extends StatefulWidget {
  final Function(bool) onThemeChanged;

  const OnboardingScreen({super.key, required this.onThemeChanged});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  final UserRepository _userRepo = UserRepository();
  int _currentPage = 0;

  final List<Map<String, dynamic>> _slides = [
    {
      'badge': 'PLANT HABITS',
      'title': 'Track Daily Habits,\nPreserve Our Planet',
      'description':
          'Transform small mindful actions into powerful sustainable rituals that compound into real environmental impact.',
      'image': 'assets/illustrations/onboarding_seeds.jpg',
      'features': ['Custom eco-habit frequencies', 'Interactive daily completion rings'],
    },
    {
      'badge': 'SCIENTIFIC METRICS',
      'title': 'Quantify Your Real\nCarbon Savings',
      'description':
          'See verified kg CO₂ offsets for every habit. View equivalent trees planted, car miles saved, and water conserved in real time.',
      'image': 'assets/illustrations/onboarding_impact.jpg',
      'features': ['Real day-by-day SQLite tracking', 'Weekly analytics & consistency charts'],
    },
    {
      'badge': 'TIERED MILESTONES',
      'title': 'Earn Badges, XP &\nClimb Earth Tiers',
      'description':
          'Level up from Eco Novice to Earth Guardian. Maintain unbroken streaks, unlock awards, and celebrate green milestones.',
      'image': 'assets/illustrations/onboarding_trophy.jpg',
      'features': ['10+ Tiered luxury award badges', 'Real-time live eco stopwatch'],
    },
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    await _userRepo.setOnboardingCompleted(true);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => AuthScreen(onThemeChanged: widget.onThemeChanged),
        transitionsBuilder: (_, anim, _, child) => FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: [
                // Top Brand Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.forestEmerald,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.eco, color: Colors.white, size: 16),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'GreenHabit',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : AppColors.forestDeep,
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: _finishOnboarding,
                        child: Text(
                          'Skip',
                          style: TextStyle(
                            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Carousel
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: (idx) => setState(() => _currentPage = idx),
                    itemCount: _slides.length,
                    itemBuilder: (context, i) {
                      final slide = _slides[i];
                      final features = slide['features'] as List<String>;

                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Illustration Image
                            Container(
                              width: 220,
                              height: 220,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.forestEmerald.withValues(alpha: 0.18),
                                  width: 4,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.forestEmerald.withValues(alpha: isDark ? 0.25 : 0.12),
                                    blurRadius: 28,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                  slide['image'] as String,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Center(
                                    child: Text('🌱', style: TextStyle(fontSize: 64)),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Badge
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF1B2F23) : AppColors.mintLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.forestEmerald.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Text(
                                slide['badge'] as String,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                  color: AppColors.forestEmerald,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Title
                            Text(
                              slide['title'] as String,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                height: 1.25,
                                letterSpacing: -0.4,
                                color: isDark ? Colors.white : AppColors.forestDeep,
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Description
                            Text(
                              slide['description'] as String,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.45,
                                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Feature check pills
                            for (final feat in features)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: const BoxDecoration(
                                        color: AppColors.forestEmerald,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.check, size: 12, color: Colors.white),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      feat,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: isDark ? Colors.white70 : AppColors.forestDeep,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),

                // Bottom Controls (Dots & Action Button)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Smooth Indicator Dots
                      Row(
                        children: List.generate(_slides.length, (index) {
                          final isCurrent = _currentPage == index;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.only(right: 6),
                            width: isCurrent ? 24 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: isCurrent ? AppColors.forestEmerald : (isDark ? Colors.white24 : Colors.black12),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          );
                        }),
                      ),

                      // Next / Finish button
                      ElevatedButton(
                        onPressed: () {
                          if (_currentPage < _slides.length - 1) {
                            _pageController.nextPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                            );
                          } else {
                            _finishOnboarding();
                          }
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _currentPage == _slides.length - 1 ? 'Get Started' : 'Next',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.arrow_forward, size: 16),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
