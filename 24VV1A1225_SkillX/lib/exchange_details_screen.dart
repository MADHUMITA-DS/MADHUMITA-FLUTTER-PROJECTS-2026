import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'chat_screen.dart';
import 'public_profile_screen.dart';
import 'rating_review_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class ExchangeDetailsScreen extends StatefulWidget {
  final String userId;
  final String partnerName;
  final String skillToLearn;
  final String skillToTeach;
  final String status;
  final int? connectionId;

  const ExchangeDetailsScreen({
    super.key,
    required this.userId,
    required this.partnerName,
    required this.skillToLearn,
    required this.skillToTeach,
    required this.status,
    this.connectionId,
  });

  @override
  State<ExchangeDetailsScreen> createState() =>
      _ExchangeDetailsScreenState();
}

class _ExchangeDetailsScreenState extends State<ExchangeDetailsScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  bool _completed = false;
  bool _loading = false;
  bool _reviewed = false;
  bool _loadingStatus = true;

  @override
  void initState() {
    super.initState();

    _loadExchangeStatus();
    _loadReviewStatus();
  }

  Future<void> _loadExchangeStatus() async {
    final connectionId = widget.connectionId;

    if (connectionId == null) {
      if (mounted) {
        setState(() {
          _completed = widget.status.toLowerCase() == 'completed';
          _loadingStatus = false;
        });
      }
      return;
    }

    try {
      final connection = await _supabase
          .from('connections')
          .select('status, completed_at')
          .eq('id', connectionId)
          .maybeSingle();

      if (!mounted) {
        return;
      }

      setState(() {
        if (connection != null) {
          _completed =
              (connection['status'] as String?)?.toLowerCase() ==
                  'completed';
        } else {
          _completed = widget.status.toLowerCase() == 'completed';
        }

        _loadingStatus = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _completed = widget.status.toLowerCase() == 'completed';
        _loadingStatus = false;
      });
    }
  }

  Future<void> _loadReviewStatus() async {
    final currentUser = _supabase.auth.currentUser;
    final connectionId = widget.connectionId;

    if (currentUser == null || connectionId == null) {
      return;
    }

    try {
      final review = await _supabase
          .from('reviews')
          .select('id')
          .eq('connection_id', connectionId)
          .eq('reviewer_id', currentUser.id)
          .maybeSingle();

      if (!mounted) {
        return;
      }

      setState(() {
        _reviewed = review != null;
      });
    } catch (_) {
      // Keep the screen usable if review status cannot be loaded.
    }
  }

  Future<void> _completeExchange() async {
    final connectionId = widget.connectionId;
    final currentUser = _supabase.auth.currentUser;

    if (connectionId == null) {
      _showMessage('Connection information is missing.');
      return;
    }

    if (currentUser == null) {
      _showMessage('Please log in again.');
      return;
    }

    final shouldComplete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: SkillXColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'Complete Exchange',
            style: TextStyle(
              color: SkillXColors.ink,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Have you completed this skill exchange with your partner?',
            style: TextStyle(
              color: SkillXColors.textSecondary,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                'Not Yet',
                style: TextStyle(
                  color: SkillXColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: SkillXColors.blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Yes, Complete',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        );
      },
    );

    if (shouldComplete != true) {
      return;
    }

    setState(() {
      _loading = true;
    });

    try {
      final connection = await _supabase
          .from('connections')
          .select('user1_id, user2_id')
          .eq('id', connectionId)
          .maybeSingle();

      if (connection == null) {
        throw Exception('Connection not found.');
      }

      final user1Id = connection['user1_id'] as String?;
      final user2Id = connection['user2_id'] as String?;

      if (user1Id != currentUser.id && user2Id != currentUser.id) {
        throw Exception(
          'You are not allowed to complete this exchange.',
        );
      }

      await _supabase
          .from('connections')
          .update({
            'status': 'completed',
            'completed_at': DateTime.now().toIso8601String(),
          })
          .eq('id', connectionId);

      if (!mounted) {
        return;
      }

      setState(() {
        _completed = true;
        _loading = false;
      });

      _showMessage('Exchange marked as completed!');

      await Future.delayed(
        const Duration(milliseconds: 500),
      );

      if (!mounted) {
        return;
      }

      _openRatingReview();
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _loading = false;
      });

      _showMessage(
        'Unable to complete exchange: ${error.toString()}',
      );
    }
  }

  void _openRatingReview() {
    final connectionId = widget.connectionId;
    final currentUser = _supabase.auth.currentUser;

    if (connectionId == null || currentUser == null) {
      _showMessage('Unable to open rating and review.');
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RatingReviewScreen(
          connectionId: connectionId,
          reviewedUserId: widget.userId,
          reviewedUserName: widget.partnerName,
        ),
      ),
    ).then((_) {
      _loadReviewStatus();
    });
  }

  void _openChat() {
    final connectionId = widget.connectionId;

    if (connectionId == null) {
      _showMessage(
        'Chat is unavailable for this exchange.',
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          connectionId: connectionId,
          partnerId: widget.userId,
          partnerName: widget.partnerName,
        ),
      ),
    );
  }

  void _openPartnerProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PublicProfileScreen(
          userId: widget.userId,
          userName: widget.partnerName,
          bio: '',
          college: '',
          department: '',
          yearOfStudy: '',
          teachingSkills: const [],
          learningSkills: const [],
        ),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: SkillXColors.ink,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final statusText = _completed ? 'Completed' : 'Active';

    return Scaffold(
      backgroundColor: SkillXColors.background,
      appBar: AppBar(
        title: Text(
          'Exchange Details',
          style: SkillXTypography.headlineSmall.copyWith(
            fontWeight: FontWeight.w700,
            color: SkillXColors.ink,
          ),
        ),
        backgroundColor: SkillXColors.background,
        foregroundColor: SkillXColors.ink,
        elevation: 0,
      ),
      body: _loadingStatus
          ? const Center(
              child: CircularProgressIndicator(
                color: SkillXColors.blue,
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                20,
                8,
                20,
                30,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Reveal(
                    delay: Duration.zero,
                    child: _buildPartnerCard(),
                  ),
                  const SizedBox(height: 18),
                  Reveal(
                    delay: const Duration(milliseconds: 80),
                    child: _buildStatusCard(statusText),
                  ),
                  const SizedBox(height: 18),
                  Reveal(
                    delay: const Duration(milliseconds: 160),
                    child: _buildSkillsCard(),
                  ),
                  const SizedBox(height: 24),
                  Reveal(
                    delay: const Duration(milliseconds: 240),
                    child: _buildActions(),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildPartnerCard() {
    return SkillXCard(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          SkillXAvatar(
            name: widget.partnerName,
            radius: 31,
            gradient: SkillXColors.gradientBluePurple,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Skill Exchange Partner',
                  style: SkillXTypography.labelMedium.copyWith(
                    color: SkillXColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  widget.partnerName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: SkillXTypography.titleLarge.copyWith(
                    color: SkillXColors.ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PressScale(
            onTap: _openPartnerProfile,
            child: Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                gradient: SkillXColors.brandLinear(),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 17,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(String statusText) {
    final isCompleted = _completed;

    final Color accent =
        isCompleted ? SkillXColors.green : SkillXColors.blue;
    final List<Color> gradient = isCompleted
        ? SkillXColors.gradientGreenCyan
        : SkillXColors.gradientBluePurple;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: SkillXColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accent.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: SkillXColors.linear(gradient),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              isCompleted
                  ? Icons.check_circle_rounded
                  : Icons.access_time_rounded,
              color: Colors.white,
              size: 27,
            ),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Exchange Status',
                style: SkillXTypography.labelMedium.copyWith(
                  color: SkillXColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                statusText,
                style: SkillXTypography.titleMedium.copyWith(
                  color: accent,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isCompleted ? 'Done' : 'In progress',
              style: SkillXTypography.labelMedium.copyWith(
                color: accent,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkillsCard() {
    return SkillXCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  gradient: SkillXColors.linear(
                    SkillXColors.gradientPurplePink,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.swap_horiz_rounded,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              Text(
                'Exchange Skills',
                style: SkillXTypography.titleMedium.copyWith(
                  color: SkillXColors.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _skillRow(
            icon: Icons.school_rounded,
            title: 'You learn',
            skill: widget.skillToLearn,
            gradient: SkillXColors.gradientBluePurple,
          ),
          Padding(
            padding: const EdgeInsets.only(
              left: 23,
              top: 5,
              bottom: 5,
            ),
            child: Container(
              width: 1,
              height: 12,
              color: SkillXColors.borderStrong,
            ),
          ),
          _skillRow(
            icon: Icons.auto_awesome_rounded,
            title: 'You teach',
            skill: widget.skillToTeach,
            gradient: SkillXColors.gradientPurplePink,
          ),
        ],
      ),
    );
  }

  Widget _skillRow({
    required IconData icon,
    required String title,
    required String skill,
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
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: Colors.white,
            size: 22,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: SkillXTypography.labelMedium.copyWith(
                  color: SkillXColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                skill.isEmpty ? 'Not specified' : skill,
                style: SkillXTypography.bodyLarge.copyWith(
                  color: SkillXColors.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActions() {
    return Column(
      children: [
        if (!_completed)
          SizedBox(
            width: double.infinity,
            child: SkillXButton(
              onPressed: _loading ? null : _completeExchange,
              type: SkillXButtonType.gradient,
              loading: _loading,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _loading
                        ? 'Completing...'
                        : 'Mark Exchange as Completed',
                  ),
                ],
              ),
            ),
          ),
        if (!_completed) const SizedBox(height: 12),
        if (!_completed)
          SizedBox(
            width: double.infinity,
            child: SkillXButton(
              onPressed: _openChat,
              type: SkillXButtonType.outline,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 20,
                    color: SkillXColors.blue,
                  ),
                  const SizedBox(width: 8),
                  const Text('Open Chat'),
                ],
              ),
            ),
          ),
        if (_completed && !_reviewed)
          SizedBox(
            width: double.infinity,
            child: SkillXButton(
              onPressed: _openRatingReview,
              type: SkillXButtonType.primary,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.star_outline_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Text('Rate & Review'),
                ],
              ),
            ),
          ),
        if (_completed && _reviewed)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: SkillXColors.green.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: SkillXColors.green.withValues(alpha: 0.40),
              ),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: SkillXColors.green,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'You have already reviewed this exchange.',
                    style: TextStyle(
                      color: SkillXColors.green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}