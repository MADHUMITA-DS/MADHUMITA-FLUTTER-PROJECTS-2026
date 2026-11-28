import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'ai_assistant_screen.dart';
import 'skill_details_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  final SupabaseClient _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _skills = [];

  bool _isLoading = true;

  static const List<IconData> _skillIcons = [
    Icons.auto_awesome_rounded,
    Icons.code_rounded,
    Icons.music_note_rounded,
    Icons.brush_rounded,
    Icons.camera_alt_rounded,
    Icons.sports_soccer_rounded,
    Icons.language_rounded,
    Icons.calculate_rounded,
    Icons.restaurant_rounded,
    Icons.design_services_rounded,
  ];

  static const List<List<Color>> _skillGradients = [
    SkillXColors.gradientBluePurple,
    SkillXColors.gradientCyanBlue,
    SkillXColors.gradientOrangePink,
    SkillXColors.gradientGreenCyan,
    SkillXColors.gradientPurplePink,
  ];

  @override
  void initState() {
    super.initState();
    _loadSkills();
  }

  Future<void> _loadSkills() async {
    try {
      final response = await _supabase
          .from('skills')
          .select('id, name, description')
          .order('name');

      final skills = <Map<String, dynamic>>[];

      for (final skill in response) {
        skills.add({
          'skill_id': skill['id'],
          'skill_name': skill['name']?.toString() ?? '',
          'description': skill['description']?.toString() ?? '',
        });
      }

      if (!mounted) return;

      setState(() {
        _skills = skills;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'Unable to load skills: $e',
        isError: true,
      );
    }
  }

  List<Map<String, dynamic>> get _filteredSkills {
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) {
      return _skills;
    }

    return _skills.where((skill) {
      final name =
          skill['skill_name']?.toString().toLowerCase() ?? '';

      final description =
          skill['description']?.toString().toLowerCase() ?? '';

      return name.contains(query) ||
          description.contains(query);
    }).toList();
  }

  void _openSkillDetails(Map<String, dynamic> skill) {
    final skillId = _toInt(skill['skill_id']);

    if (skillId == null) {
      _showMessage(
        'Unable to open this skill.',
        isError: true,
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SkillDetailsScreen(
          skillId: skillId,
          skillName:
              skill['skill_name']?.toString() ?? '',
          category: '',
          description:
              skill['description']?.toString() ?? '',
        ),
      ),
    );
  }

  int? _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }

  void _openAiAssistant() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AiAssistantScreen(),
      ),
    );
  }

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
          backgroundColor:
              isError ? SkillXColors.red : SkillXColors.ink,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final results = _filteredSkills;

    return Scaffold(
      backgroundColor: SkillXColors.background,
      appBar: AppBar(
        backgroundColor: SkillXColors.background,
        foregroundColor: SkillXColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 24,
        title: const Text(
          'Explore',
          style: SkillXTypography.displaySmall,
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                24,
                8,
                24,
                0,
              ),
              child: SkillXTextField(
                controller: _searchController,
                hint: 'Search skills...',
                icon: Icons.search_rounded,
                onChanged: (_) {
                  setState(() {});
                },
                suffixIcon: _searchController.text.isNotEmpty
                    ? Icons.clear_rounded
                    : null,
                onToggleObscure:
                    _searchController.text.isNotEmpty
                        ? () {
                            _searchController.clear();
                            setState(() {});
                          }
                        : null,
              ),
            ),

            const SizedBox(height: 20),

            // ------------------------------------------------
            // SKILLX AI BANNER
            // ------------------------------------------------

            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
              child: PressScale(
                scale: 0.98,
                onTap: _openAiAssistant,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                  decoration: BoxDecoration(
                    gradient: SkillXColors.linear(
                        SkillXColors.gradientPurplePink),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: SkillXColors.purple.withValues(alpha: 0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ask SkillX AI',
                              style: SkillXTypography.titleMedium.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Describe a learning goal — I’ll match you with real mentors.',
                              style: SkillXTypography.bodySmall.copyWith(
                                fontSize: 12,
                                height: 1.35,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ------------------------------------------------
            // HEADER ROW
            // ------------------------------------------------

            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: SkillXSectionHeader(
                      title: 'Explore Skills',
                      iconColor: SkillXColors.blue,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: SkillXColors.linear(
                          SkillXColors.gradientBluePurple),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${results.length}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Find people who can teach you a skill.',
                  style: SkillXTypography.bodySmall.copyWith(
                    fontSize: 13,
                    color: SkillXColors.textSecondary,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            Expanded(
              child: _isLoading
                  ? SkillXLoadingList()
                  : results.isEmpty
                      ? _buildEmptyState()
                      : RefreshIndicator(
                          color: SkillXColors.blue,
                          backgroundColor: SkillXColors.surface,
                          onRefresh: _loadSkills,
                          child: ListView.builder(
                            physics:
                                const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(
                              24,
                              4,
                              24,
                              25,
                            ),
                            itemCount: results.length,
                            itemBuilder: (context, index) {
                              return _buildSkillCard(
                                results[index],
                                index,
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkillCard(
    Map<String, dynamic> skill,
    int index,
  ) {
    final String skillName =
        skill['skill_name']?.toString() ?? '';

    final String description =
        skill['description']?.toString() ?? '';

    final gradient =
        _skillGradients[index % _skillGradients.length];
    final icon = _skillIcons[index % _skillIcons.length];

    return Reveal(
      delay: Duration(
        milliseconds: (index % 6) * 40,
      ),
      child: PressScale(
        scale: 0.985,
        onTap: () => _openSkillDetails(skill),
        child: Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: SkillXColors.surface,
            borderRadius: BorderRadius.circular(19),
            border: Border.all(
              color: SkillXColors.border,
            ),
            boxShadow: [
              BoxShadow(
                color: SkillXColors.ink.withValues(alpha: 0.05),
                blurRadius: 13,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: SkillXColors.linear(gradient),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: gradient.first
                              .withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(
                      icon,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),

                  const SizedBox(width: 13),

                  Expanded(
                    child: Text(
                      skillName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: SkillXTypography.titleLarge
                          .copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 15),

              Text(
                description.isEmpty
                    ? 'Learn this skill from other students.'
                    : description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: SkillXTypography.bodySmall.copyWith(
                  fontSize: 13,
                  height: 1.5,
                  color: SkillXColors.textSecondary,
                ),
              ),

              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                height: 45,
                child: OutlinedButton.icon(
                  onPressed: () {
                    _openSkillDetails(skill);
                  },
                  icon: const Icon(
                    Icons.people_alt_outlined,
                    size: 18,
                  ),
                  label: const Text(
                    'Find People',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: gradient.first,
                    side: BorderSide(
                      color: gradient.first.withValues(alpha: 0.4),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: SkillXEmptyState(
          icon: Icons.search_off_rounded,
          title: 'No skills found',
          message: 'Try searching for another skill.',
          iconGradient: SkillXColors.gradientBluePurple,
        ),
      ),
    );
  }
}