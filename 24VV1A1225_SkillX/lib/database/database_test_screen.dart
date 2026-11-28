import 'package:flutter/material.dart';

import 'database_service.dart';
import '../theme/skillx_colors.dart';
import '../theme/skillx_typography.dart';
import '../widgets/skillx_animation.dart';
import '../widgets/skillx_ui.dart';

class DatabaseTestScreen extends StatefulWidget {
  const DatabaseTestScreen({super.key});

  @override
  State<DatabaseTestScreen> createState() => _DatabaseTestScreenState();
}

class _DatabaseTestScreenState extends State<DatabaseTestScreen> {
  final DatabaseService _databaseService = DatabaseService();

  List<Map<String, dynamic>> _skills = [];
  bool _loading = true;
  String _message = 'Checking database...';

  @override
  void initState() {
    super.initState();
    _testDatabase();
  }

  Future<void> _testDatabase() async {
    try {
      final skills = await _databaseService.getAllSkills();

      if (!mounted) return;

      setState(() {
        _skills = skills;
        _loading = false;
        _message =
            'SQLite is working successfully. '
            '${skills.length} skills found.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _message = 'Database error: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SkillXColors.background,
      appBar: AppBar(
        backgroundColor: SkillXColors.background,
        foregroundColor: SkillXColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                gradient: SkillXColors.linear(
                  SkillXColors.gradientGreenCyan,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.storage_rounded,
                size: 21,
                color: Colors.white,
              ),
            ),
            Text(
              'SQLite Database Test',
              style: SkillXTypography.headlineSmall.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: SkillXColors.ink,
              ),
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                color: SkillXColors.blue,
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Reveal(
                    delay: Duration.zero,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: SkillXColors.linear(
                          SkillXColors.gradientGreenCyan,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color:
                                  Colors.white.withValues(alpha: 0.22),
                              borderRadius:
                                  BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.check_circle_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _message,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  Text(
                    'Skills stored in SQLite',
                    style: SkillXTypography.titleMedium.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: SkillXColors.ink,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Expanded(
                    child: _skills.isEmpty
                        ? ListView(
                            physics:
                                const AlwaysScrollableScrollPhysics(),
                            children: [
                              const SizedBox(height: 60),
                              SkillXEmptyState(
                                icon: Icons.storage_outlined,
                                title: 'No skills found',
                                message:
                                    'SQLite has not created any skill records yet.',
                                iconColor: SkillXColors.green,
                                iconGradient:
                                    SkillXColors.gradientGreenCyan,
                              ),
                            ],
                          )
                        : ListView.builder(
                            itemCount: _skills.length,
                            itemBuilder: (context, index) {
                              final skill = _skills[index];

                              return StaggeredReveal(
                                index: index,
                                child: SkillXCard(
                                  margin:
                                      const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          gradient:
                                              SkillXColors.linear(
                                            SkillXColors
                                                .gradientGreenCyan,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(13),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          '${skill['skill_id']}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 13),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              skill['skill_name']
                                                  as String,
                                              style: const TextStyle(
                                                fontWeight:
                                                    FontWeight.w700,
                                                color: SkillXColors.ink,
                                                fontSize: 15,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              skill['category']
                                                  as String,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: SkillXColors
                                                    .textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(
                                        Icons
                                            .chevron_right_rounded,
                                        color: SkillXColors
                                            .textTertiary,
                                      ),
                                    ],
                                  ),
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