import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'public_profile_screen.dart';
import 'send_exchange_request_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class SkillDetailsScreen extends StatefulWidget {
  final int skillId;
  final String skillName;
  final String category;
  final String description;

  const SkillDetailsScreen({
    super.key,
    required this.skillId,
    required this.skillName,
    required this.category,
    required this.description,
  });

  @override
  State<SkillDetailsScreen> createState() =>
      _SkillDetailsScreenState();
}

class _SkillDetailsScreenState extends State<SkillDetailsScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _providers = [];

  bool _isLoading = true;

  static const List<Color> _headerGradient =
      SkillXColors.gradientBluePurple;

  @override
  void initState() {
    super.initState();
    _loadProviders();
  }

  // ============================================================
  // LOAD REAL STUDENTS WHO TEACH THIS SKILL
  // ============================================================

  Future<void> _loadProviders() async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      if (!mounted) return;

      setState(() {
        _providers = [];
        _isLoading = false;
      });

      _showMessage(
        'Please login to view students.',
        isError: true,
      );

      return;
    }

    try {
      // --------------------------------------------------------
      // STEP 1:
      // Find users who have this skill as "teach"
      // --------------------------------------------------------

      final skillRows = await _supabase
          .from('user_skills')
          .select('user_id, skill_id')
          .eq('skill_id', widget.skillId)
          .eq('skill_type', 'teach');

      final userIds = <String>[];

      for (final row in skillRows) {
        final userId = row['user_id']?.toString();

        if (userId == null || userId.isEmpty) {
          continue;
        }

        // Do not show the currently logged-in user.
        if (userId == currentUser.id) {
          continue;
        }

        if (!userIds.contains(userId)) {
          userIds.add(userId);
        }
      }

      // No other student teaches this skill.
      if (userIds.isEmpty) {
        if (!mounted) return;

        setState(() {
          _providers = [];
          _isLoading = false;
        });

        return;
      }

      // --------------------------------------------------------
      // STEP 2:
      // Get the real profiles of those users
      // --------------------------------------------------------

      final profileRows = await _supabase
          .from('profiles')
          .select(
            'id, full_name, email, profile_image, bio, college, department, year_of_study',
          )
          .inFilter('id', userIds);

      final profileMap = <String, Map<String, dynamic>>{};

      for (final profile in profileRows) {
        final row = Map<String, dynamic>.from(profile);

        final id = row['id']?.toString();

        if (id != null && id.isNotEmpty) {
          profileMap[id] = row;
        }
      }

      // --------------------------------------------------------
      // STEP 3:
      // Build provider list
      // --------------------------------------------------------

      final providers = <Map<String, dynamic>>[];

      for (final userId in userIds) {
        final profile = profileMap[userId];

        if (profile == null) {
          continue;
        }

        providers.add({
          'user_id': userId,
          'skill_id': widget.skillId,
          'skill_name': widget.skillName,
          'full_name':
              profile['full_name']?.toString() ?? 'Student',
          'email':
              profile['email']?.toString() ?? '',
          'profile_image':
              profile['profile_image']?.toString(),
          'bio':
              profile['bio']?.toString() ?? '',
          'college':
              profile['college']?.toString() ?? '',
          'department':
              profile['department']?.toString() ?? '',
          'year_of_study':
              profile['year_of_study']?.toString() ?? '',
        });
      }

      if (!mounted) return;

      setState(() {
        _providers = providers;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint(
        'SkillDetails provider loading error: $e',
      );

      if (!mounted) return;

      setState(() {
        _providers = [];
        _isLoading = false;
      });

      _showMessage(
        'Failed to load students: $e',
        isError: true,
      );
    }
  }

  // ============================================================
  // OPEN PUBLIC PROFILE
  // ============================================================

  void _openPublicProfile(
    Map<String, dynamic> provider,
  ) {
    final userId =
        provider['user_id']?.toString();

    if (userId == null || userId.isEmpty) {
      _showMessage(
        'Invalid student profile.',
        isError: true,
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PublicProfileScreen(
          userId: userId,
          initialSkillId:
              _toInt(provider['skill_id']),
          userName:
              provider['full_name']?.toString() ??
                  'Student',
          profileImage:
              provider['profile_image']?.toString(),
          bio:
              provider['bio']?.toString() ?? '',
          college:
              provider['college']?.toString() ?? '',
          department:
              provider['department']?.toString() ?? '',
          yearOfStudy:
              provider['year_of_study']?.toString() ??
                  '',
          teachingSkills: [
            widget.skillName,
          ],
          learningSkills: const [],
        ),
      ),
    );
  }

  // ============================================================
  // SEND EXCHANGE REQUEST
  // ============================================================

  Future<void> _sendRequest(
    Map<String, dynamic> provider,
  ) async {
    final receiverId =
        provider['user_id']?.toString();

    if (receiverId == null || receiverId.isEmpty) {
      _showMessage(
        'Invalid student account.',
        isError: true,
      );
      return;
    }

    final receiverName =
        provider['full_name']?.toString() ??
            'Student';

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            SendExchangeRequestScreen(
          receiverId: receiverId,
          receiverName: receiverName,
          skillToLearnId: widget.skillId,
          skillToLearn: widget.skillName,
        ),
      ),
    );

    if (result == true && mounted) {
      _showMessage(
        'Exchange request sent successfully.',
      );
    }
  }

  // ============================================================
  // INTEGER HELPER
  // ============================================================

  int? _toInt(dynamic value) {
    if (value == null) {
      return null;
    }

    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(value.toString());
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
            borderRadius:
                BorderRadius.circular(14),
          ),
        ),
      );
  }

  // ============================================================
  // BUILD
  // ============================================================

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
          widget.skillName,
          style: SkillXTypography.titleLarge.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: RefreshIndicator(
        color: SkillXColors.blue,
        backgroundColor: SkillXColors.surface,
        onRefresh: _loadProviders,
        child: _isLoading
            ? const SkillXLoadingList()
            : _buildContent(),
      ),
    );
  }

  // ============================================================
  // CONTENT
  // ============================================================

  Widget _buildContent() {
    return ListView(
      physics:
          const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        24,
        6,
        24,
        30,
      ),
      children: [
        // ------------------------------------------------------
        // SKILL HERO
        // ------------------------------------------------------

        Reveal(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient:
                  SkillXColors.linear(_headerGradient),
              borderRadius:
                  BorderRadius.circular(22),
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
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                if (widget.category.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white
                          .withValues(alpha: 0.18),
                      borderRadius:
                          BorderRadius.circular(10),
                    ),
                    child: Text(
                      widget.category,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: Colors.white
                            .withValues(alpha: 0.18),
                        borderRadius:
                            BorderRadius.circular(17),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        widget.skillName,
                        style: TextStyle(
                          fontFamily: SkillXFonts.display,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 15),

                Text(
                  widget.description.isEmpty
                      ? 'Find students who can teach you this skill.'
                      : widget.description,
                  style: SkillXTypography.bodyMedium
                      .copyWith(
                    color:
                        Colors.white.withValues(alpha: 0.9),
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 29),

        // ------------------------------------------------------
        // PROVIDER TITLE
        // ------------------------------------------------------

        SkillXSectionHeader(
          icon: Icons.people_alt_rounded,
          title: 'Students who teach ${widget.skillName}',
          iconColor: SkillXColors.blue,
        ),

        const SizedBox(height: 7),

        Padding(
          padding: const EdgeInsets.only(left: 44),
          child: Text(
            _providers.isEmpty
                ? 'No students are offering this skill yet.'
                : '${_providers.length} student${_providers.length == 1 ? '' : 's'} available',
            style: SkillXTypography.bodySmall.copyWith(
              fontSize: 13,
              color: SkillXColors.textSecondary,
            ),
          ),
        ),

        const SizedBox(height: 15),

        // ------------------------------------------------------
        // EMPTY STATE
        // ------------------------------------------------------

        if (_providers.isEmpty)
          SkillXEmptyState(
            icon: Icons.people_outline_rounded,
            title: 'No providers found yet',
            message:
                'Students who select this skill as a teaching skill will appear here.',
            iconGradient: SkillXColors.gradientCyanBlue,
          )
        else
          ..._providers.map(
            (provider) =>
                _buildProviderCard(provider),
          ),
      ],
    );
  }

  // ============================================================
  // PROVIDER CARD
  // ============================================================

  Widget _buildProviderCard(
    Map<String, dynamic> provider,
  ) {
    final name =
        provider['full_name']?.toString() ??
            'Student';

    final bio =
        provider['bio']?.toString() ?? '';

    final college =
        provider['college']?.toString() ?? '';

    final department =
        provider['department']?.toString() ?? '';

    final year =
        provider['year_of_study']?.toString() ?? '';

    final image =
        provider['profile_image']?.toString();

    return Reveal(
      child: PressScale(
        scale: 0.99,
        child: Container(
          margin:
              const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: SkillXColors.surface,
            borderRadius:
                BorderRadius.circular(19),
            border: Border.all(
              color: SkillXColors.border,
            ),
            boxShadow: [
              BoxShadow(
                color:
                    SkillXColors.ink.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  // ------------------------------------------------
                  // PROFILE IMAGE
                  // ------------------------------------------------

                  image != null && image.isNotEmpty
                      ? SkillXProfileImage(
                          url: image,
                          fallback: name,
                          radius: 29,
                        )
                      : Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            gradient: SkillXColors.linear(
                                SkillXColors.gradientBluePurple),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person_rounded,
                            color: Colors.white,
                            size: 29,
                          ),
                        ),

                  const SizedBox(width: 14),

                  // ------------------------------------------------
                  // USER INFORMATION
                  // ------------------------------------------------

                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow:
                              TextOverflow.ellipsis,
                          style: SkillXTypography.titleLarge
                              .copyWith(fontWeight: FontWeight.w800),
                        ),

                        if (college.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            college,
                            maxLines: 1,
                            overflow:
                                TextOverflow.ellipsis,
                            style:
                                SkillXTypography.bodySmall.copyWith(
                              color:
                                  SkillXColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],

                        if (department.isNotEmpty ||
                            year.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            [
                              if (department.isNotEmpty)
                                department,
                              if (year.isNotEmpty)
                                'Year $year',
                            ].join(' • '),
                            maxLines: 1,
                            overflow:
                                TextOverflow.ellipsis,
                            style:
                                SkillXTypography.bodySmall.copyWith(
                              color:
                                  SkillXColors.textSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      gradient: SkillXColors.linear(
                          SkillXColors.gradientCyanBlue),
                      borderRadius:
                          BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.school_outlined,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),

              // ----------------------------------------------------
              // BIO
              // ----------------------------------------------------

              if (bio.isNotEmpty) ...[
                const SizedBox(height: 15),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: SkillXColors.surfaceSoft,
                    borderRadius:
                        BorderRadius.circular(13),
                  ),
                  child: Text(
                    bio,
                    maxLines: 3,
                    overflow:
                        TextOverflow.ellipsis,
                    style: SkillXTypography.bodySmall
                        .copyWith(
                      fontSize: 12.5,
                      height: 1.45,
                      color: SkillXColors.textSecondary,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 15),

              // ----------------------------------------------------
              // ACTION BUTTONS
              // ----------------------------------------------------

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _openPublicProfile(
                        provider,
                      ),
                      icon: const Icon(
                        Icons.person_outline_rounded,
                        size: 17,
                      ),
                      label: const Text(
                        'View Profile',
                      ),
                      style:
                          OutlinedButton.styleFrom(
                        foregroundColor:
                            SkillXColors.blue,
                        side: BorderSide(
                          color: SkillXColors.blue
                              .withValues(alpha: 0.4),
                        ),
                        minimumSize:
                            const Size(0, 45),
                        shape:
                            RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(13),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: SkillXButton(
                      onPressed: () =>
                          _sendRequest(provider),
                      type: SkillXButtonType.gradient,
                      gradient:
                          SkillXColors.gradientBluePurple,
                      height: 45,
                      radius: 13,
                      child: const Row(
                        mainAxisAlignment:
                            MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.swap_horiz_rounded,
                            size: 18,
                          ),
                          SizedBox(width: 6),
                          Text('Request'),
                        ],
                      ),
                    ),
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