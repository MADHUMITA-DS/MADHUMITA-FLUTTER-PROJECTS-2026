import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'home_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

enum SkillSetupMode {
  teach,
  learn,
  both,
}

class SkillsSetupScreen extends StatefulWidget {
  final SkillSetupMode mode;

  const SkillsSetupScreen({
    super.key,
    this.mode = SkillSetupMode.both,
  });

  @override
  State<SkillsSetupScreen> createState() => _SkillsSetupScreenState();
}

class _SkillsSetupScreenState extends State<SkillsSetupScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  final SupabaseClient _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _skills = [];

  final Set<int> _teachingSkills = {};
  final Set<int> _learningSkills = {};

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isAddingSkill = false;

  // ============================================================
  // MODE HELPERS
  // ============================================================

  bool get _isTeachMode => widget.mode == SkillSetupMode.teach;

  bool get _isLearnMode => widget.mode == SkillSetupMode.learn;

  bool get _isBothMode => widget.mode == SkillSetupMode.both;

  String get _screenTitle {
    if (_isTeachMode) {
      return 'Skills I Can Teach';
    }

    if (_isLearnMode) {
      return 'Skills I Want to Learn';
    }

    return 'Skills Setup';
  }

  String get _saveButtonText {
    if (_isTeachMode) {
      return 'Save Teaching Skills';
    }

    if (_isLearnMode) {
      return 'Save Learning Skills';
    }

    return 'Continue';
  }

  // ============================================================
  // SECTION ACCENTS
  // ============================================================

  List<Color> get _teachGradient => SkillXColors.gradientBluePurple;

  List<Color> get _learnGradient => SkillXColors.gradientGreenCyan;

  Color get _teachColor => SkillXColors.blue;

  Color get _learnColor => SkillXColors.cyan;

  // ============================================================
  // FILTERED SKILLS
  // ============================================================

  List<Map<String, dynamic>> get _filteredSkills {
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) {
      return _skills;
    }

    return _skills.where((skill) {
      final name =
          skill['skill_name']?.toString().toLowerCase() ?? '';

      return name.contains(query);
    }).toList();
  }

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();
    _loadSkills();
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ============================================================
  // LOAD SKILLS
  // ============================================================

  Future<void> _loadSkills() async {
    try {
      final user = _supabase.auth.currentUser;

      if (user == null) {
        if (!mounted) return;

        setState(() {
          _isLoading = false;
        });

        _showMessage(
          'User session not found. Please login again.',
          isError: true,
        );

        return;
      }

      // ----------------------------------------------------------
      // Load predefined skills
      // ----------------------------------------------------------

      final skillsResponse = await _supabase
          .from('skills')
          .select('id, name')
          .order('name');

      final loadedSkills = <Map<String, dynamic>>[];

      for (final skill in skillsResponse) {
        final skillId = int.tryParse(
          skill['id'].toString(),
        );

        if (skillId == null) {
          continue;
        }

        loadedSkills.add({
          'skill_id': skillId,
          'skill_name': skill['name']?.toString() ?? '',
        });
      }

      // ----------------------------------------------------------
      // Load user's existing selections
      // ----------------------------------------------------------

      final userSkillsResponse = await _supabase
          .from('user_skills')
          .select('skill_id, skill_type')
          .eq('user_id', user.id);

      _teachingSkills.clear();
      _learningSkills.clear();

      for (final row in userSkillsResponse) {
        final skillId = int.tryParse(
          row['skill_id'].toString(),
        );

        if (skillId == null) {
          continue;
        }

        final type =
            row['skill_type']?.toString().toLowerCase();

        if (type == 'teach' || type == 'teaching') {
          _teachingSkills.add(skillId);
        } else if (type == 'learn' || type == 'learning') {
          _learningSkills.add(skillId);
        }
      }

      if (!mounted) return;

      setState(() {
        _skills = loadedSkills;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'Failed to load skills: $e',
        isError: true,
      );
    }
  }

  // ============================================================
  // TOGGLE TEACHING SKILL
  // ============================================================

  void _toggleTeaching(int skillId) {
    if (_isSaving) return;

    setState(() {
      if (_teachingSkills.contains(skillId)) {
        _teachingSkills.remove(skillId);
      } else {
        _teachingSkills.add(skillId);

        // Same skill cannot be both teach and learn.
        _learningSkills.remove(skillId);
      }
    });
  }

  // ============================================================
  // TOGGLE LEARNING SKILL
  // ============================================================

  void _toggleLearning(int skillId) {
    if (_isSaving) return;

    setState(() {
      if (_learningSkills.contains(skillId)) {
        _learningSkills.remove(skillId);
      } else {
        _learningSkills.add(skillId);

        // Same skill cannot be both teach and learn.
        _teachingSkills.remove(skillId);
      }
    });
  }

  // ============================================================
  // ADD NEW SKILL
  // ============================================================

  Future<void> _showAddSkillDialog() async {
    if (_isAddingSkill || _isSaving) {
      return;
    }

    final controller = TextEditingController();

    final skillName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: SkillXColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            'Add New Skill',
            style: SkillXTypography.headlineMedium,
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            cursorColor: SkillXColors.blue,
            decoration: InputDecoration(
              hintText: 'Example: 3D Modeling',
              hintStyle: SkillXTypography.bodyMedium.copyWith(
                color: SkillXColors.textTertiary,
              ),
              filled: true,
              fillColor: SkillXColors.surface,
              prefixIcon: const Icon(
                Icons.auto_awesome_outlined,
                color: SkillXColors.blue,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: SkillXColors.borderStrong,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: SkillXColors.borderStrong,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: SkillXColors.blue,
                  width: 1.5,
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(color: SkillXColors.textSecondary),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                final name = controller.text.trim();

                if (name.isEmpty) {
                  return;
                }

                Navigator.pop(
                  dialogContext,
                  name,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: SkillXColors.blue,
                foregroundColor: Colors.white,
              ),
              child: const Text('Add Skill'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (skillName == null || skillName.trim().isEmpty) {
      return;
    }

    await _addSkill(skillName.trim());
  }

  // ============================================================
  // INSERT NEW SKILL INTO SUPABASE
  // ============================================================

  Future<void> _addSkill(String skillName) async {
    if (_isAddingSkill) {
      return;
    }

    setState(() {
      _isAddingSkill = true;
    });

    try {
      // Check if skill already exists.
      final existing = await _supabase
          .from('skills')
          .select('id, name')
          .ilike('name', skillName)
          .maybeSingle();

      int skillId;

      if (existing != null) {
        skillId = int.parse(existing['id'].toString());

        _showMessage(
          '$skillName already exists. Added it to your selection.',
        );
      } else {
        final inserted = await _supabase
            .from('skills')
            .insert({
              'name': skillName,
              'description': '$skillName skill',
            })
            .select('id, name')
            .single();

        skillId = int.parse(
          inserted['id'].toString(),
        );

        _showMessage(
          '$skillName added successfully.',
        );
      }

      // Add it to the displayed list if not already there.
      final alreadyInList = _skills.any(
        (skill) =>
            int.tryParse(skill['skill_id'].toString()) ==
            skillId,
      );

      if (!alreadyInList) {
        _skills.add({
          'skill_id': skillId,
          'skill_name': skillName,
        });

        _skills.sort(
          (a, b) => a['skill_name']
              .toString()
              .toLowerCase()
              .compareTo(
                b['skill_name']
                    .toString()
                    .toLowerCase(),
              ),
        );
      }

      // Automatically select the new skill in the
      // section from which the user added it.
      if (_isTeachMode) {
        _teachingSkills.add(skillId);
        _learningSkills.remove(skillId);
      } else if (_isLearnMode) {
        _learningSkills.add(skillId);
        _teachingSkills.remove(skillId);
      }

      if (_isBothMode) {
        // In normal setup, don't automatically decide
        // teach vs learn. The user can select it manually.
      }

      if (!mounted) return;

      setState(() {});
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Unable to add skill: $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isAddingSkill = false;
        });
      }
    }
  }

  // ============================================================
  // SAVE SKILLS
  // ============================================================

  Future<void> _saveSkills() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      _showMessage(
        'User session not found. Please login again.',
        isError: true,
      );
      return;
    }

    if (_isTeachMode && _teachingSkills.isEmpty) {
      _showMessage(
        'Please select at least one skill you can teach.',
      );
      return;
    }

    if (_isLearnMode && _learningSkills.isEmpty) {
      _showMessage(
        'Please select at least one skill you want to learn.',
      );
      return;
    }

    if (_isBothMode) {
      if (_teachingSkills.isEmpty) {
        _showMessage(
          'Please select at least one skill you can teach.',
        );
        return;
      }

      if (_learningSkills.isEmpty) {
        _showMessage(
          'Please select at least one skill you want to learn.',
        );
        return;
      }
    }

    if (_isSaving) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      // ----------------------------------------------------------
      // IMPORTANT:
      // In teach-only mode, delete only old teaching skills.
      //
      // In learn-only mode, delete only old learning skills.
      //
      // In both mode, replace both.
      // ----------------------------------------------------------

      if (_isTeachMode) {
        await _supabase
            .from('user_skills')
            .delete()
            .eq('user_id', user.id)
            .eq('skill_type', 'teach');

        final rows = _teachingSkills.map(
          (skillId) {
            return {
              'user_id': user.id,
              'skill_id': skillId,
              'skill_type': 'teach',
            };
          },
        ).toList();

        if (rows.isNotEmpty) {
          await _supabase
              .from('user_skills')
              .insert(rows);
        }
      } else if (_isLearnMode) {
        await _supabase
            .from('user_skills')
            .delete()
            .eq('user_id', user.id)
            .eq('skill_type', 'learn');

        final rows = _learningSkills.map(
          (skillId) {
            return {
              'user_id': user.id,
              'skill_id': skillId,
              'skill_type': 'learn',
            };
          },
        ).toList();

        if (rows.isNotEmpty) {
          await _supabase
              .from('user_skills')
              .insert(rows);
        }
      } else {
        // Normal registration / complete setup.
        await _supabase
            .from('user_skills')
            .delete()
            .eq('user_id', user.id);

        final rows = <Map<String, dynamic>>[];

        for (final skillId in _teachingSkills) {
          rows.add({
            'user_id': user.id,
            'skill_id': skillId,
            'skill_type': 'teach',
          });
        }

        for (final skillId in _learningSkills) {
          rows.add({
            'user_id': user.id,
            'skill_id': skillId,
            'skill_type': 'learn',
          });
        }

        if (rows.isNotEmpty) {
          await _supabase
              .from('user_skills')
              .insert(rows);
        }
      }

      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      // ----------------------------------------------------------
      // Teach/Learn mode:
      // Return to My Profile.
      //
      // Normal mode:
      // Continue to Home.
      // ----------------------------------------------------------

      if (_isBothMode) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const HomeScreen(),
          ),
        );
      } else {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      _showMessage(
        'Failed to save skills: $e',
        isError: true,
      );
    }
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: isError ? SkillXColors.red : SkillXColors.ink,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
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
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  // ============================================================
  // SKILL CHIP (colorful + animated)
  // ============================================================

  Widget _buildSkillChip(
    Map<String, dynamic> skill,
    bool teaching,
  ) {
    final skillId = int.tryParse(
      skill['skill_id'].toString(),
    );

    if (skillId == null) {
      return const SizedBox.shrink();
    }

    final skillName = skill['skill_name']?.toString() ?? '';

    final selected = teaching
        ? _teachingSkills.contains(skillId)
        : _learningSkills.contains(skillId);

    final color = teaching ? _teachColor : _learnColor;

    return SkillChip(
      label: skillName,
      selected: selected,
      color: color,
      icon: selected ? Icons.check_rounded : null,
      onTap: () {
        if (teaching) {
          _toggleTeaching(skillId);
        } else {
          _toggleLearning(skillId);
        }
      },
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _buildSectionTitle({
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Color> gradient,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            gradient: SkillXColors.linear(gradient),
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: gradient.first.withValues(alpha: 0.25),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: SkillXTypography.headlineSmall),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: SkillXTypography.bodySmall.copyWith(
                  color: SkillXColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // PROGRESS
  // ============================================================

  Widget _buildProgressIndicator() {
    if (!_isBothMode) {
      return const SizedBox.shrink();
    }

    return Row(
      children: [
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            height: 7,
            decoration: BoxDecoration(
              gradient: SkillXColors.linear(_teachGradient),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            height: 7,
            decoration: BoxDecoration(
              gradient: SkillXColors.linear(_learnGradient),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // SELECTION SUMMARY
  // ============================================================

  Widget _buildSelectionSummary() {
    if (_isTeachMode) {
      if (_teachingSkills.isEmpty) return const SizedBox.shrink();
      return _buildSummaryCard(
        gradient: _teachGradient,
        icon: Icons.school_rounded,
        text:
            '${_teachingSkills.length} teaching skill${_teachingSkills.length == 1 ? '' : 's'} selected',
      );
    }

    if (_isLearnMode) {
      if (_learningSkills.isEmpty) return const SizedBox.shrink();
      return _buildSummaryCard(
        gradient: _learnGradient,
        icon: Icons.auto_stories_rounded,
        text:
            '${_learningSkills.length} learning skill${_learningSkills.length == 1 ? '' : 's'} selected',
      );
    }

    if (_teachingSkills.isEmpty && _learningSkills.isEmpty) {
      return const SizedBox.shrink();
    }

    return _buildSummaryCard(
      gradient: SkillXColors.gradientBluePurple,
      icon: Icons.check_circle_rounded,
      text:
          '${_teachingSkills.length} teaching  •  ${_learningSkills.length} learning',
      trailing: SkillXCard(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        radius: 30,
        shadow: false,
        child: Text(
          '${_teachingSkills.length + _learningSkills.length}',
          style: SkillXTypography.labelLarge.copyWith(
            color: SkillXColors.blue,
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard({
    required List<Color> gradient,
    required IconData icon,
    required String text,
    Widget? trailing,
  }) {
    return SkillXCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      radius: 17,
      shadow: false,
      borderColor: SkillXColors.border,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: SkillXColors.linear(gradient),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: SkillXTypography.titleMedium.copyWith(fontSize: 14),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }

  // ============================================================
  // ADD SKILL BUTTON
  // ============================================================

  Widget _buildAddSkillButton() {
    return PressScale(
      onTap: _isAddingSkill ? null : _showAddSkillDialog,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          color: SkillXColors.surfaceSoft,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: SkillXColors.borderStrong,
            style: BorderStyle.solid,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: SkillXColors.brandLinear(),
                borderRadius: BorderRadius.circular(11),
              ),
              child: _isAddingSkill
                  ? const Padding(
                      padding: EdgeInsets.all(9),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isAddingSkill ? 'Adding skill...' : 'Add a new skill',
                    style: SkillXTypography.titleMedium.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Can’t find your skill? Add it here.',
                    style: SkillXTypography.bodySmall.copyWith(
                      color: SkillXColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 15,
              color: SkillXColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final filteredSkills = _filteredSkills;

    return Scaffold(
      backgroundColor: SkillXColors.background,
      appBar: AppBar(
        title: Text(_screenTitle),
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: IconButton(
            onPressed: _isSaving ? null : () => Navigator.pop(context),
            style: IconButton.styleFrom(
              backgroundColor: SkillXColors.surface,
              side: const BorderSide(color: SkillXColors.border),
            ),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: SizedBox(
                  width: 34,
                  height: 34,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: SkillXColors.blue,
                  ),
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 25),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Reveal(child: _buildProgressIndicator()),

                          if (_isBothMode)
                            const SizedBox(height: 28)
                          else
                            const SizedBox(height: 18),

                          // ------------------------------------------------
                          // HERO HEADER
                          // ------------------------------------------------

                          Reveal(
                            delay: const Duration(milliseconds: 80),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(22),
                              decoration: BoxDecoration(
                                gradient: SkillXColors.linear(
                                    SkillXColors.gradientBluePurple),
                                borderRadius: BorderRadius.circular(22),
                                boxShadow: [
                                  BoxShadow(
                                    color: SkillXColors.blue
                                        .withValues(alpha: 0.25),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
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
                                          color: Colors.white
                                              .withValues(alpha: 0.18),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: Icon(
                                          _isTeachMode
                                              ? Icons.school_rounded
                                              : _isLearnMode
                                                  ? Icons.auto_stories_rounded
                                                  : Icons.auto_awesome_rounded,
                                          color: Colors.white,
                                          size: 24,
                                        ),
                                      ),
                                      const Spacer(),
                                      if (_isBothMode)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.18),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          child: const Text(
                                            'STEP 2 OF 2',
                                            style: TextStyle(
                                              fontFamily: SkillXFonts.body,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.8,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 18),
                                  Text(
                                    _isTeachMode
                                        ? 'Choose what you can teach'
                                        : _isLearnMode
                                            ? 'Choose what you want to learn'
                                            : 'Build your skill profile',
                                    style: TextStyle(
                                      fontFamily: SkillXFonts.display,
                                      fontSize: 26,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.4,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _isTeachMode
                                        ? 'Select the skills you already know and can share with other students.'
                                        : _isLearnMode
                                            ? 'Select the skills you want to learn from other students.'
                                            : 'Choose what you can teach and what you would like to learn.',
                                    style: SkillXTypography.bodyMedium
                                        .copyWith(
                                      color: Colors.white.withValues(alpha: 0.9),
                                      height: 1.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          // ------------------------------------------------
                          // SEARCH
                          // ------------------------------------------------

                          SkillXTextField(
                            controller: _searchController,
                            hint: 'Search skills...',
                            icon: Icons.search_rounded,
                            enabled: !_isSaving,
                            suffixIcon: _searchController.text.isNotEmpty
                                ? Icons.clear_rounded
                                : null,
                            onToggleObscure: _searchController.text.isNotEmpty
                                ? () {
                                    if (_isSaving) return;
                                    _searchController.clear();
                                    setState(() {});
                                  }
                                : null,
                            onChanged: (_) => setState(() {}),
                          ),

                          const SizedBox(height: 24),

                          // ------------------------------------------------
                          // TEACHING SECTION
                          // ------------------------------------------------

                          if (_isTeachMode || _isBothMode) ...[
                            _buildSectionTitle(
                              icon: Icons.school_rounded,
                              title: 'Skills I Can Teach',
                              subtitle: 'Share skills you already know.',
                              gradient: _teachGradient,
                            ),
                            const SizedBox(height: 16),
                            _buildSkillList(filteredSkills, true),
                            const SizedBox(height: 14),
                            _buildAddSkillButton(),
                          ],

                          // ------------------------------------------------
                          // LEARNING SECTION
                          // ------------------------------------------------

                          if (_isLearnMode || _isBothMode) ...[
                            if (_isBothMode) const SizedBox(height: 30),

                            _buildSectionTitle(
                              icon: Icons.auto_stories_rounded,
                              title: 'Skills I Want to Learn',
                              subtitle: 'Choose skills you want to improve.',
                              gradient: _learnGradient,
                            ),
                            const SizedBox(height: 16),
                            _buildSkillList(filteredSkills, false),
                            const SizedBox(height: 14),
                            _buildAddSkillButton(),
                          ],

                          const SizedBox(height: 22),

                          _buildSelectionSummary(),
                        ],
                      ),
                    ),
                  ),

                  // ------------------------------------------------
                  // SAVE / CONTINUE BUTTON
                  // ------------------------------------------------

                  Container(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                    decoration: const BoxDecoration(
                      color: SkillXColors.background,
                    ),
                    child: SkillXButton(
                      onPressed: _isSaving ? null : _saveSkills,
                      type: SkillXButtonType.gradient,
                      gradient: _isTeachMode
                          ? _teachGradient
                          : _isLearnMode
                              ? _learnGradient
                              : SkillXColors.gradientBluePurple,
                      loading: _isSaving,
                      height: 56,
                      radius: 18,
                      child: _isSaving
                          ? const Text('Saving skills...')
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(_saveButtonText),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 19,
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

  // ============================================================
  // SKILL LIST
  // ============================================================

  Widget _buildSkillList(
    List<Map<String, dynamic>> skills,
    bool teaching,
  ) {
    if (skills.isEmpty) {
      return SkillXCard(
        padding: const EdgeInsets.all(18),
        radius: 16,
        shadow: false,
        borderColor: SkillXColors.border,
        child: Row(
          children: [
            const Icon(
              Icons.search_off_rounded,
              color: SkillXColors.textTertiary,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'No skills found. Try another search or add a new skill.',
                style: SkillXTypography.bodySmall.copyWith(
                  color: SkillXColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: skills
          .map(
            (skill) => _buildSkillChip(skill, teaching),
          )
          .toList(),
    );
  }
}