import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'report_block_screen.dart';
import 'send_exchange_request_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class PublicProfileScreen extends StatefulWidget {
  final String userId;
  final int? initialSkillId;

  final String userName;
  final String? profileImage;
  final String bio;
  final String college;
  final String department;
  final String yearOfStudy;

  final List<String> teachingSkills;
  final List<String> learningSkills;

  const PublicProfileScreen({
    super.key,
    required this.userId,
    this.initialSkillId,
    required this.userName,
    this.profileImage,
    required this.bio,
    required this.college,
    required this.department,
    required this.yearOfStudy,
    required this.teachingSkills,
    required this.learningSkills,
  });

  @override
  State<PublicProfileScreen> createState() =>
      _PublicProfileScreenState();
}

class _PublicProfileScreenState
    extends State<PublicProfileScreen> {
  final SupabaseClient _supabase =
      Supabase.instance.client;

  bool _isLoading = true;
  bool _isSendingRequest = false;

  String _userName = '';
  String? _profileImage;
  String _bio = '';
  String _college = '';
  String _department = '';
  String _yearOfStudy = '';

  List<String> _teachingSkills = [];
  List<String> _learningSkills = [];

  double _averageRating = 0;
  int _reviewCount = 0;

  List<Map<String, dynamic>> _reviews = [];

  int? _selectedTeachingSkillId;
  String? _selectedTeachingSkill;

  bool get _isOwnProfile =>
      _supabase.auth.currentUser?.id == widget.userId;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  // ============================================================
  // LOAD PROFILE
  // ============================================================

  Future<void> _loadProfile() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      // --------------------------------------------------------
      // PROFILE
      // --------------------------------------------------------

      final profile = await _supabase
          .from('profiles')
          .select(
            'id, full_name, email, college, department, '
            'year_of_study, bio, profile_image',
          )
          .eq('id', widget.userId)
          .maybeSingle();

      // --------------------------------------------------------
      // USER SKILLS
      // --------------------------------------------------------

      final skillResponse = await _supabase
          .from('user_skills')
          .select(
            'skill_id, skill_type, skills(id, name)',
          )
          .eq('user_id', widget.userId);

      final teachingRows =
          <Map<String, dynamic>>[];

      final teachingNames = <String>[];
      final learningNames = <String>[];

      for (final item in skillResponse) {
        final row =
            Map<String, dynamic>.from(item);

        final skill = row['skills'];

        final skillName = skill is Map
            ? skill['name']?.toString() ?? ''
            : '';

        final skillId =
            _toInt(row['skill_id']);

        if (row['skill_type'] == 'teach') {
          teachingRows.add({
            'skill_id': skillId,
            'skill_name': skillName,
          });

          if (skillName.isNotEmpty) {
            teachingNames.add(skillName);
          }
        }

        if (row['skill_type'] == 'learn') {
          if (skillName.isNotEmpty) {
            learningNames.add(skillName);
          }
        }
      }

      // --------------------------------------------------------
      // REVIEWS
      // --------------------------------------------------------

      double averageRating = 0;
      int reviewCount = 0;

      final reviews =
          <Map<String, dynamic>>[];

      final reviewRows = await _supabase
          .from('reviews')
          .select(
            'rating, review_text, reviewer_id, created_at',
          )
          .eq('reviewed_user_id', widget.userId)
          .order(
            'created_at',
            ascending: false,
          );

      if (reviewRows.isNotEmpty) {
        final ratings = reviewRows
            .map(
              (row) => _toInt(row['rating']) ?? 0,
            )
            .where((rating) => rating > 0)
            .toList();

        if (ratings.isNotEmpty) {
          averageRating =
              ratings.reduce((a, b) => a + b) /
                  ratings.length;
        }

        reviewCount = ratings.length;

        // ------------------------------------------------------
        // GET REVIEWER NAMES
        // ------------------------------------------------------

        final reviewerIds = reviewRows
            .map(
              (row) =>
                  row['reviewer_id']?.toString(),
            )
            .where(
              (id) =>
                  id != null &&
                  id.isNotEmpty,
            )
            .toSet()
            .toList();

        final reviewerNames =
            <String, String>{};

        if (reviewerIds.isNotEmpty) {
          final reviewerProfiles =
              await _supabase
                  .from('profiles')
                  .select('id, full_name')
                  .inFilter(
                    'id',
                    reviewerIds,
                  );

          for (final row
              in reviewerProfiles) {
            reviewerNames[
                    row['id'].toString()] =
                row['full_name']
                        ?.toString() ??
                    'SkillX User';
          }
        }

        for (final row in reviewRows) {
          final reviewerId =
              row['reviewer_id']
                  ?.toString();

          reviews.add({
            'reviewer_name':
                reviewerNames[reviewerId] ??
                    'SkillX User',
            'review_text':
                row['review_text'],
            'rating':
                row['rating'],
          });
        }
      }

      if (!mounted) return;

      // --------------------------------------------------------
      // SET PROFILE DATA
      // --------------------------------------------------------

      _userName =
          profile?['full_name']?.toString() ??
              widget.userName;

      _profileImage =
          profile?['profile_image']?.toString();

      if (_profileImage == null ||
          _profileImage!.trim().isEmpty) {
        _profileImage =
            widget.profileImage;
      }

      _bio =
          profile?['bio']?.toString() ??
              widget.bio;

      _college =
          profile?['college']?.toString() ??
              widget.college;

      _department =
          profile?['department']?.toString() ??
              widget.department;

      _yearOfStudy =
          profile?['year_of_study']
                  ?.toString() ??
              widget.yearOfStudy;

      _teachingSkills =
          teachingNames;

      _learningSkills =
          learningNames;

      _averageRating =
          averageRating;

      _reviewCount =
          reviewCount;

      _reviews =
          reviews;

      // --------------------------------------------------------
      // SELECT TEACHING SKILL
      // --------------------------------------------------------

      if (teachingRows.isNotEmpty) {
        Map<String, dynamic> selected =
            teachingRows.first;

        if (widget.initialSkillId != null) {
          for (final skill
              in teachingRows) {
            if (skill['skill_id'] ==
                widget.initialSkillId) {
              selected = skill;
              break;
            }
          }
        }

        _selectedTeachingSkillId =
            _toInt(
          selected['skill_id'],
        );

        _selectedTeachingSkill =
            selected['skill_name']
                ?.toString();
      }

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      debugPrint(
        'Public profile error: $e',
      );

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

  // ============================================================
  // SEND EXCHANGE REQUEST
  // ============================================================

  Future<void> _sendExchangeRequest() async {
    if (_isOwnProfile) return;

    if (_selectedTeachingSkillId ==
            null ||
        _selectedTeachingSkill == null) {
      _showMessage(
        'This user has no teaching skills available.',
        isError: true,
      );
      return;
    }

    setState(() {
      _isSendingRequest = true;
    });

    try {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              SendExchangeRequestScreen(
            receiverId: widget.userId,
            receiverName: _userName,
            skillToLearnId:
                _selectedTeachingSkillId!,
            skillToLearn:
                _selectedTeachingSkill!,
          ),
        ),
      );

      if (!mounted) return;

      setState(() {
        _isSendingRequest = false;
      });
    } catch (e) {
      debugPrint(
        'Open exchange request error: $e',
      );

      if (!mounted) return;

      setState(() {
        _isSendingRequest = false;
      });

      _showMessage(
        'Unable to open exchange request.',
        isError: true,
      );
    }
  }

  // ============================================================
  // REPORT / BLOCK
  // ============================================================

  Future<void> _openReportBlock() async {
    final result =
        await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ReportBlockScreen(
          userName: _userName,
          userId: widget.userId,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      Navigator.pop(
        context,
        true,
      );
    }
  }

  // ============================================================
  // INTEGER CONVERSION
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

    return int.tryParse(
      value.toString(),
    );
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
          behavior:
              SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(14),
          ),
        ),
      );
  }

  // ============================================================
  // PROFILE AVATAR
  // ============================================================

  Widget _buildProfileAvatar() {
    if (_profileImage != null &&
        _profileImage!.trim().isNotEmpty) {
      return Container(
        width: 112,
        height: 112,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: SkillXColors.brandLinear(),
        ),
        child: Container(
          padding: const EdgeInsets.all(3),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: SkillXColors.surface,
          ),
          child: SkillXAvatar(
            url: _profileImage!,
            name: _userName,
            radius: 46,
            ring: false,
          ),
        ),
      );
    }

    return Container(
      width: 112,
      height: 112,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: SkillXColors.brandLinear(),
      ),
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: SkillXColors.surface,
        ),
        child: Center(
          child: Container(
            width: 86,
            height: 86,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SkillXColors.linear(
                  SkillXColors.gradientBluePurple),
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
  // CARD
  // ============================================================

  Widget _buildCard({
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: SkillXColors.surface,
        borderRadius:
            BorderRadius.circular(17),
        border: Border.all(
          color: SkillXColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: SkillXColors.ink.withValues(
              alpha: 0.04,
            ),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _buildSectionTitle(
    String title, {
    IconData? icon,
    List<Color>? gradient,
  }) {
    return Padding(
      padding:
          const EdgeInsets.only(
        bottom: 11,
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: SkillXColors.linear(
                    gradient ??
                        SkillXColors.gradientBluePurple),
                borderRadius:
                    BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                size: 18,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Text(
            title,
            style: SkillXTypography.titleLarge
                .copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SKILL CHIP
  // ============================================================

  Widget _buildSkillChip(
    String skill,
  ) {
    return SkillChip(
      label: skill,
      color: SkillXColors.blue,
      selected: true,
      icon: Icons.check_rounded,
      onTap: null,
    );
  }

  Widget _buildLearningSkillChip(
    String skill,
  ) {
    return SkillChip(
      label: skill,
      color: SkillXColors.cyan,
      selected: true,
      icon: Icons.check_rounded,
      onTap: null,
    );
  }

  // ============================================================
  // RATING BADGE
  // ============================================================

  Widget _buildRating() {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: SkillXColors.orange.withValues(alpha: 0.12),
        borderRadius:
            BorderRadius.circular(13),
      ),
      child: Row(
        mainAxisSize:
            MainAxisSize.min,
        children: [
          const Icon(
            Icons.star_rounded,
            color: SkillXColors.orange,
            size: 21,
          ),
          const SizedBox(width: 5),
          Text(
            _averageRating
                .toStringAsFixed(1),
            style: SkillXTypography.titleMedium
                .copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(width: 5),
          Text(
            '($_reviewCount reviews)',
            style:
                SkillXTypography.bodySmall.copyWith(
              fontSize: 12,
              color: SkillXColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // REVIEWS
  // ============================================================

  Widget _buildReviews() {
    if (_reviews.isEmpty) {
      return _buildCard(
        child: Column(
          children: [
            const Icon(
              Icons.rate_review_outlined,
              size: 32,
              color: SkillXColors.blue,
            ),
            const SizedBox(height: 12),
            const Text(
              'No reviews yet',
              style: SkillXTypography.titleMedium,
            ),
            const SizedBox(height: 5),
            Text(
              'Reviews will appear here after completed exchanges.',
              textAlign:
                  TextAlign.center,
              style: SkillXTypography.bodySmall
                  .copyWith(
                fontSize: 12.5,
                color: SkillXColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children:
          _reviews.map((review) {
        final rating =
            _toInt(
                  review['rating'],
                ) ??
                0;

        return Reveal(
          child: Container(
            width: double.infinity,
            margin:
                const EdgeInsets.only(
              bottom: 12,
            ),
            padding:
                const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color:
                  SkillXColors.surface,
              borderRadius:
                  BorderRadius.circular(17),
              border: Border.all(
                color: SkillXColors.border,
              ),
              boxShadow: [
                BoxShadow(
                  color: SkillXColors.ink
                      .withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: SkillXColors.linear(
                            SkillXColors.gradientOrangePink),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        size: 20,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(
                      width: 10,
                    ),
                    Expanded(
                      child: Text(
                        review[
                                    'reviewer_name']
                                ?.toString() ??
                            'SkillX User',
                        style:
                            SkillXTypography.titleMedium
                                .copyWith(
                          fontWeight:
                              FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Row(
                      children:
                          List.generate(
                        5,
                        (index) => Icon(
                          index < rating
                              ? Icons
                                  .star_rounded
                              : Icons
                                  .star_border_rounded,
                          size: 16,
                          color:
                              SkillXColors.orange,
                        ),
                      ),
                    ),
                  ],
                ),
                if ((review[
                                'review_text']
                            ?.toString()
                            .trim() ??
                        '')
                    .isNotEmpty) ...[
                  const SizedBox(
                    height: 12,
                  ),
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.all(
                      12,
                    ),
                    decoration:
                        BoxDecoration(
                      color:
                          SkillXColors.surfaceSoft,
                      borderRadius:
                          BorderRadius.circular(
                        11,
                      ),
                    ),
                    child: Text(
                      review[
                              'review_text']
                          .toString(),
                      style:
                          SkillXTypography.bodySmall.copyWith(
                        fontSize: 13,
                        height: 1.4,
                        color:
                            SkillXColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // ============================================================
  // EDUCATION INFO ROW
  // ============================================================

  Widget _buildInfoRow(
    IconData icon,
    String title,
    String value, {
    List<Color> gradient =
        SkillXColors.gradientBluePurple,
  }) {
    if (value.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding:
          const EdgeInsets.only(
        bottom: 15,
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: SkillXColors.linear(gradient),
              borderRadius:
                  BorderRadius.circular(11),
            ),
            child: Icon(
              icon,
              size: 19,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style:
                      SkillXTypography.bodySmall.copyWith(
                    fontSize: 11.5,
                    color:
                        SkillXColors.textSecondary,
                  ),
                ),
                const SizedBox(
                  height: 3,
                ),
                Text(
                  value,
                  style:
                      SkillXTypography.bodyMedium.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    return Scaffold(
      backgroundColor:
          SkillXColors.background,
      appBar: AppBar(
        backgroundColor:
            SkillXColors.background,
        foregroundColor:
            SkillXColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'Profile',
          style: SkillXTypography.titleLarge
              .copyWith(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (!_isLoading &&
              !_isOwnProfile)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                tooltip: 'Report / Block',
                onPressed:
                    _openReportBlock,
                icon: const Icon(
                  Icons.more_horiz_rounded,
                  color: SkillXColors.textSecondary,
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const SkillXLoadingList()
          : RefreshIndicator(
              color:
                  SkillXColors.blue,
              backgroundColor:
                  SkillXColors.surface,
              onRefresh:
                  _loadProfile,
              child: ListView(
                physics:
                    const AlwaysScrollableScrollPhysics(),
                padding:
                    const EdgeInsets.fromLTRB(
                  20,
                  8,
                  20,
                  30,
                ),
                children: [
                  // ------------------------------------------------
                  // PROFILE HERO
                  // ------------------------------------------------

                  Reveal(
                    child: Container(
                      width: double.infinity,
                      padding:
                          const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        gradient: SkillXColors.linear(
                            SkillXColors.gradientBluePurple),
                        borderRadius:
                            BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: SkillXColors.blue
                                .withValues(alpha: 0.25),
                            blurRadius: 20,
                            offset:
                                const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          _buildProfileAvatar(),
                          const SizedBox(
                            height: 14,
                          ),
                          Text(
                            _userName,
                            textAlign:
                                TextAlign.center,
                            style: TextStyle(
                              fontFamily:
                                  SkillXFonts.display,
                              fontSize: 24,
                              fontWeight:
                                  FontWeight.w800,
                              letterSpacing: -0.3,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(
                            height: 5,
                          ),
                          Text(
                            'SkillX Member',
                            style:
                                SkillXTypography.bodySmall
                                    .copyWith(
                              fontSize: 12.5,
                              color: Colors.white70,
                            ),
                          ),
                          if (_reviewCount > 0 ||
                              _averageRating > 0) ...[
                            const SizedBox(
                              height: 12,
                            ),
                            _buildRating(),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(
                    height: 18,
                  ),

                  // ------------------------------------------------
                  // ABOUT
                  // ------------------------------------------------

                  if (_bio.trim().isNotEmpty) ...[
                    _buildSectionTitle(
                      'About',
                      icon: Icons
                          .person_outline_rounded,
                    ),
                    _buildCard(
                      child: Text(
                        _bio,
                        style:
                            SkillXTypography.bodySmall.copyWith(
                          fontSize: 13.5,
                          height: 1.55,
                          color:
                              SkillXColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 18,
                    ),
                  ],

                  // ------------------------------------------------
                  // EDUCATION
                  // ------------------------------------------------

                  _buildSectionTitle(
                    'Education',
                    icon: Icons
                        .school_outlined,
                    gradient: SkillXColors.gradientCyanBlue,
                  ),

                  _buildCard(
                    child: Column(
                      children: [
                        _buildInfoRow(
                          Icons
                              .school_outlined,
                          'College',
                          _college,
                        ),
                        _buildInfoRow(
                          Icons
                              .account_balance_outlined,
                          'Department',
                          _department,
                          gradient:
                              SkillXColors.gradientPurplePink,
                        ),
                        _buildInfoRow(
                          Icons
                              .calendar_today_outlined,
                          'Year of Study',
                          _yearOfStudy,
                          gradient:
                              SkillXColors.gradientGreenCyan,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(
                    height: 18,
                  ),

                  // ------------------------------------------------
                  // TEACHING SKILLS
                  // ------------------------------------------------

                  if (_teachingSkills
                      .isNotEmpty) ...[
                    _buildSectionTitle(
                      'Skills I Can Teach',
                      icon: Icons
                          .auto_awesome_outlined,
                      gradient:
                          SkillXColors.gradientBluePurple,
                    ),
                    _buildCard(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            _teachingSkills
                                .map(
                                  _buildSkillChip,
                                )
                                .toList(),
                      ),
                    ),
                    const SizedBox(
                      height: 18,
                    ),
                  ],

                  // ------------------------------------------------
                  // LEARNING SKILLS
                  // ------------------------------------------------

                  if (_learningSkills
                      .isNotEmpty) ...[
                    _buildSectionTitle(
                      'Skills I Want to Learn',
                      icon: Icons
                          .menu_book_outlined,
                      gradient:
                          SkillXColors.gradientGreenCyan,
                    ),
                    _buildCard(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            _learningSkills
                                .map(
                                  _buildLearningSkillChip,
                                )
                                .toList(),
                      ),
                    ),
                    const SizedBox(
                      height: 18,
                    ),
                  ],

                  // ------------------------------------------------
                  // REVIEWS
                  // ------------------------------------------------

                  _buildSectionTitle(
                    'Reviews',
                    icon: Icons
                        .rate_review_outlined,
                    gradient: SkillXColors.gradientOrangePink,
                  ),

                  _buildReviews(),

                  // ------------------------------------------------
                  // ACTIONS
                  // ------------------------------------------------

                  if (!_isOwnProfile) ...[
                    const SizedBox(
                      height: 22,
                    ),

                    SkillXButton(
                      onPressed:
                          _isSendingRequest
                              ? null
                              : _sendExchangeRequest,
                      type: SkillXButtonType.gradient,
                      gradient:
                          SkillXColors.gradientBluePurple,
                      loading:
                          _isSendingRequest,
                      height: 52,
                      radius: 14,
                      child: Row(
                        mainAxisAlignment:
                            MainAxisAlignment.center,
                        children: [
                          Icon(
                            _isSendingRequest
                                ? Icons.hourglass_top_rounded
                                : Icons
                                    .swap_horiz_rounded,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _isSendingRequest
                                ? 'Opening...'
                                : 'Send Exchange Request',
                            style: const TextStyle(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(
                      height: 10,
                    ),

                    OutlinedButton.icon(
                      onPressed:
                          _openReportBlock,
                      icon:
                          const Icon(
                        Icons.flag_outlined,
                        color: SkillXColors.red,
                      ),
                      label:
                          Text(
                        'Report / Block User',
                        style: TextStyle(
                          color:
                              SkillXColors.red,
                        ),
                      ),
                      style:
                          OutlinedButton.styleFrom(
                        minimumSize:
                            const Size(
                          double.infinity,
                          48,
                        ),
                        side: BorderSide(
                          color: SkillXColors.red
                              .withValues(alpha: 0.4),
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
                  ],
                ],
              ),
            ),
    );
  }
}