import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'chat_list_screen.dart';
import 'edit_profile_screen.dart';
import 'my_exchanges_screen.dart';
import 'settings_screen.dart';
import 'skills_setup_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class MyProfileScreen extends StatefulWidget {
  const MyProfileScreen({super.key});

  @override
  State<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends State<MyProfileScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  String _name = '';
  String _email = '';
  String _bio = '';
  String _college = '';
  String _department = '';
  String _yearOfStudy = '';
  String? _profileImage;

  List<String> _teachingSkills = [];
  List<String> _learningSkills = [];

  bool _isLoading = true;
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      return;
    }

    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final profile = await _supabase
          .from('profiles')
          .select(
            'full_name, email, bio, college, department, '
            'year_of_study, profile_image',
          )
          .eq('id', user.id)
          .maybeSingle();

      final userSkills = await _supabase
          .from('user_skills')
          .select('skill_type, skills(name)')
          .eq('user_id', user.id);

      final teaching = <String>[];
      final learning = <String>[];

      for (final row in userSkills) {
        final skillType =
            row['skill_type']?.toString().toLowerCase();

        final skillData = row['skills'];

        String? skillName;

        if (skillData is Map) {
          skillName = skillData['name']?.toString();
        }

        if (skillName == null || skillName.trim().isEmpty) {
          continue;
        }

        if (skillType == 'teach') {
          teaching.add(skillName);
        } else if (skillType == 'learn') {
          learning.add(skillName);
        }
      }

      if (!mounted) return;

      setState(() {
        _name =
            profile?['full_name']?.toString() ??
            user.userMetadata?['full_name']?.toString() ??
            '';

        _email =
            profile?['email']?.toString() ??
            user.email ??
            '';

        _bio = profile?['bio']?.toString() ?? '';
        _college = profile?['college']?.toString() ?? '';
        _department =
            profile?['department']?.toString() ?? '';
        _yearOfStudy =
            profile?['year_of_study']?.toString() ?? '';
        _profileImage =
            profile?['profile_image']?.toString();

        _teachingSkills = teaching;
        _learningSkills = learning;

        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'Failed to load profile.',
        isError: true,
      );
    }
  }

  Future<void> _editProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditProfileScreen(
          name: _name,
          bio: _bio,
          college: _college,
          department: _department,
          yearOfStudy: _yearOfStudy,
          profileImage: _profileImage,
        ),
      ),
    );

    if (!mounted) return;

    await _loadProfile();
  }

  Future<void> _openSettings() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SettingsScreen(
          userName: _name,
          userEmail: _email,
        ),
      ),
    );

    if (!mounted) return;

    await _loadProfile();
  }

  // ============================================================
  // OPEN DAILY ACTIVITY
  // ============================================================

  Future<void> _openExchanges() async {
    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const MyExchangesScreen(),
      ),
    );
  }

  Future<void> _openChats() async {
    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ChatListScreen(),
      ),
    );
  }

  // ============================================================
  // OPEN SKILLS SETUP
  // ============================================================

  Future<void> _openSkillSetup(
    SkillSetupMode mode,
  ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SkillsSetupScreen(
          mode: mode,
        ),
      ),
    );

    if (!mounted) return;

    await _loadProfile();
  }

  // ============================================================
  // LOGOUT
  // ============================================================

  Future<void> _logout() async {
    if (_isLoggingOut) {
      return;
    }

    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: SkillXColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Log out?',
            style: SkillXTypography.titleLarge
                .copyWith(fontWeight: FontWeight.w800),
          ),
          content: Text(
            'You can log back in anytime.',
            style: SkillXTypography.bodyMedium.copyWith(
              color: SkillXColors.textSecondary,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: SkillXColors.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    SkillXColors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Log out'),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true) {
      return;
    }

    if (!mounted) return;

    setState(() {
      _isLoggingOut = true;
    });

    try {
      await _supabase.auth.signOut();

      if (!mounted) return;

      Navigator.of(context).popUntil(
        (route) => route.isFirst,
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isLoggingOut = false;
      });

      _showMessage(
        'Unable to log out. Please try again.',
        isError: true,
      );
    }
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
          backgroundColor: isError
              ? SkillXColors.red
              : SkillXColors.ink,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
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
        title: Text(
          'My Profile',
          style: SkillXTypography.titleLarge
              .copyWith(fontWeight: FontWeight.w800),
        ),
        actions: [
          PressScale(
            scale: 0.9,
            child: IconButton(
              onPressed:
                  _isLoading ? null : _openSettings,
              tooltip: 'Settings',
              icon: const Icon(
                Icons.settings_outlined,
                color: SkillXColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const SkillXLoadingList()
            : RefreshIndicator(
                color: SkillXColors.blue,
                backgroundColor: SkillXColors.surface,
                onRefresh: _loadProfile,
                child: SingleChildScrollView(
                  physics:
                      const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    8,
                    20,
                    32,
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Reveal(child: _buildProfileHeader()),

                      const SizedBox(height: 18),

                      SkillXButton(
                        onPressed: _editProfile,
                        type: SkillXButtonType.gradient,
                        gradient:
                            SkillXColors.gradientBluePurple,
                        height: 50,
                        radius: 14,
                        child: const Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.edit_outlined,
                              size: 19,
                              color: Colors.white,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Edit Profile',
                              style: TextStyle(
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 26),

                      StaggeredReveal(
                        index: 0,
                        child: Row(
                          children: [
                            Expanded(
                              child: _activityCard(
                                icon:
                                    Icons.swap_horiz_rounded,
                                title: 'My Exchanges',
                                subtitle:
                                    'Requests & backups',
                                gradient: SkillXColors
                                    .gradientBluePurple,
                                onTap: _openExchanges,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _activityCard(
                                icon:
                                    Icons.chat_bubble_rounded,
                                title: 'Chats',
                                subtitle: 'Messages',
                                gradient: SkillXColors
                                    .gradientCyanBlue,
                                onTap: _openChats,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 26),

                      _sectionTitle(
                        Icons.person_outline_rounded,
                        'About Me',
                        gradient:
                            SkillXColors.gradientBluePurple,
                      ),

                      const SizedBox(height: 10),

                      _infoCard(
                        child: Text(
                          _bio.isEmpty
                              ? 'Add a short introduction about yourself.'
                              : _bio,
                          style: SkillXTypography.bodySmall
                              .copyWith(
                            fontSize: 13.5,
                            height: 1.55,
                            color: SkillXColors.textSecondary,
                          ),
                        ),
                      ),

                      const SizedBox(height: 22),

                      _sectionTitle(
                        Icons.school_outlined,
                        'Education',
                        gradient:
                            SkillXColors.gradientCyanBlue,
                      ),

                      const SizedBox(height: 10),

                      _infoCard(
                        child: Column(
                          children: [
                            _infoRow(
                              Icons.account_balance_outlined,
                              _college,
                              'College not added',
                              SkillXColors.gradientBluePurple,
                            ),
                            _infoDivider(),
                            _infoRow(
                              Icons.menu_book_outlined,
                              _department,
                              'Department not added',
                              SkillXColors.gradientPurplePink,
                            ),
                            _infoDivider(),
                            _infoRow(
                              Icons.calendar_today_outlined,
                              _yearOfStudy,
                              'Year not added',
                              SkillXColors.gradientGreenCyan,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 22),

                      _buildSkillSection(
                        title: 'Skills I Can Teach',
                        icon: Icons.school_rounded,
                        skills: _teachingSkills,
                        emptyText:
                            'No teaching skills added yet.',
                        mode: SkillSetupMode.teach,
                        color: SkillXColors.blue,
                        gradient:
                            SkillXColors.gradientBluePurple,
                      ),

                      const SizedBox(height: 22),

                      _buildSkillSection(
                        title: 'Skills I Want to Learn',
                        icon: Icons.auto_stories_rounded,
                        skills: _learningSkills,
                        emptyText:
                            'No learning skills added yet.',
                        mode: SkillSetupMode.learn,
                        color: SkillXColors.cyan,
                        gradient:
                            SkillXColors.gradientGreenCyan,
                      ),

                      const SizedBox(height: 30),

                      PressScale(
                        scale: 0.98,
                        child: SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: OutlinedButton.icon(
                            onPressed:
                                _isLoggingOut
                                    ? null
                                    : _logout,
                            icon: _isLoggingOut
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child:
                                        CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color:
                                          SkillXColors.red,
                                    ),
                                  )
                                : const Icon(
                                    Icons.logout_rounded,
                                  ),
                            label: Text(
                              _isLoggingOut
                                  ? 'Logging out...'
                                  : 'Log Out',
                            ),
                            style:
                                OutlinedButton.styleFrom(
                              foregroundColor:
                                  SkillXColors.red,
                              side: BorderSide(
                                color: SkillXColors.red
                                    .withValues(alpha: 0.35),
                              ),
                              shape:
                                  RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(
                                  14,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  // ============================================================
  // PROFILE HEADER
  // ============================================================

  Widget _buildProfileHeader() {
    return Stack(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(
            20,
            26,
            20,
            22,
          ),
          decoration: BoxDecoration(
            gradient: SkillXColors.linear(
                SkillXColors.gradientBluePurple),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: SkillXColors.blue.withValues(alpha: 0.25),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildProfileAvatar(),

              const SizedBox(height: 15),

              Text(
                _name.isEmpty ? 'Your Name' : _name,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: SkillXFonts.display,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                _email.isEmpty ? 'SkillX Member' : _email,
                textAlign: TextAlign.center,
                style: SkillXTypography.bodySmall.copyWith(
                  fontSize: 12.5,
                  color: Colors.white70,
                ),
              ),

              const SizedBox(height: 13),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      size: 16,
                      color: Colors.white,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'SkillX Member',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProfileAvatar() {
    if (_profileImage != null &&
        _profileImage!.trim().isNotEmpty) {
      return Container(
        width: 108,
        height: 108,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          shape: BoxShape.circle,
        ),
        child: SkillXAvatar(
          url: _profileImage!,
          name: _name,
          radius: 48,
          ring: false,
        ),
      );
    }

    return Container(
      width: 108,
      height: 108,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        shape: BoxShape.circle,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: SkillXColors.surface,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              gradient: SkillXColors.linear(
                  SkillXColors.gradientBluePurple),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_rounded,
              size: 46,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _sectionTitle(
    IconData icon,
    String title, {
    List<Color> gradient =
        SkillXColors.gradientBluePurple,
  }) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            gradient: SkillXColors.linear(gradient),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 18,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: SkillXTypography.titleLarge
              .copyWith(fontWeight: FontWeight.w800),
        ),
      ],
    );
  }

  // ============================================================
  // ACTIVITY SHORTCUT CARD
  // ============================================================

  Widget _activityCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Color> gradient,
    required VoidCallback onTap,
  }) {
    return PressScale(
      scale: 0.97,
      child: Material(
        color: SkillXColors.surface,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(17),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: SkillXColors.border,
              ),
              boxShadow: [
                BoxShadow(
                  color: SkillXColors.ink.withValues(alpha: 0.035),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: SkillXColors.linear(gradient),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color:
                            gradient.first.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(
                    icon,
                    size: 21,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: SkillXTypography.titleMedium
                      .copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SkillXTypography.bodySmall.copyWith(
                    fontSize: 11.5,
                    color: SkillXColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SKILL SECTION WITH +
  // ============================================================

  Widget _buildSkillSection({
    required String title,
    required IconData icon,
    required List<String> skills,
    required String emptyText,
    required SkillSetupMode mode,
    required Color color,
    required List<Color> gradient,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _sectionTitle(icon, title, gradient: gradient),
            ),
            PressScale(
              scale: 0.9,
              child: Material(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(11),
                child: InkWell(
                  borderRadius: BorderRadius.circular(11),
                  onTap: () => _openSkillSetup(mode),
                  child: SizedBox(
                    width: 38,
                    height: 38,
                    child: Icon(
                      Icons.add_rounded,
                      color: color,
                      size: 23,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        if (skills.isEmpty)
          PressScale(
            scale: 0.98,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _openSkillSetup(mode),
              child: _infoCard(
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        gradient: SkillXColors.linear(gradient),
                        borderRadius:
                            BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.add_circle_outline_rounded,
                        size: 19,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        emptyText,
                        style: SkillXTypography.bodySmall
                            .copyWith(
                          fontSize: 13,
                          color: SkillXColors.textSecondary,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: SkillXColors.textTertiary,
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          _infoCard(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: skills.map((skill) {
                return SkillChip(
                  label: skill,
                  color: color,
                  selected: true,
                  icon: Icons.check_rounded,
                  onTap: () => _openSkillSetup(mode),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  Widget _infoCard({
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: SkillXColors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: SkillXColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: SkillXColors.ink.withValues(alpha: 0.035),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _infoRow(
    IconData icon,
    String value,
    String emptyText,
    List<Color> gradient,
  ) {
    final hasValue = value.trim().isNotEmpty;
    final displayText = hasValue ? value : emptyText;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            gradient: SkillXColors.linear(gradient),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            size: 19,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              displayText,
              style: SkillXTypography.bodyMedium.copyWith(
                fontSize: 13.5,
                height: 1.4,
                color: hasValue
                    ? SkillXColors.ink
                    : SkillXColors.textTertiary,
                fontWeight: hasValue
                    ? FontWeight.w600
                    : FontWeight.w400,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _infoDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Divider(
        height: 1,
        color: SkillXColors.border,
      ),
    );
  }
}