import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class RatingReviewScreen extends StatefulWidget {
  final int connectionId;
  final String reviewedUserId;
  final String reviewedUserName;

  const RatingReviewScreen({
    super.key,
    required this.connectionId,
    required this.reviewedUserId,
    required this.reviewedUserName,
  });

  @override
  State<RatingReviewScreen> createState() =>
      _RatingReviewScreenState();
}

class _RatingReviewScreenState
    extends State<RatingReviewScreen> {
  final SupabaseClient _supabase =
      Supabase.instance.client;

  final TextEditingController _reviewController =
      TextEditingController();

  int _rating = 0;
  bool _loading = false;
  bool _alreadyReviewed = false;
  bool _checkingReview = true;

  @override
  void initState() {
    super.initState();
    _checkReview();
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _checkReview() async {
    final currentUser =
        _supabase.auth.currentUser;

    if (currentUser == null) {
      if (!mounted) return;

      setState(() {
        _checkingReview = false;
      });

      return;
    }

    try {
      final review = await _supabase
          .from('reviews')
          .select('id')
          .eq('connection_id', widget.connectionId)
          .eq('reviewer_id', currentUser.id)
          .maybeSingle();

      if (!mounted) return;

      setState(() {
        _alreadyReviewed = review != null;
        _checkingReview = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _checkingReview = false;
      });
    }
  }

  Future<void> _submitReview() async {
    final currentUser =
        _supabase.auth.currentUser;

    if (currentUser == null) {
      _showMessage('Please login again.');
      return;
    }

    if (_rating == 0) {
      _showMessage('Please select a rating.');
      return;
    }

    if (_alreadyReviewed) {
      _showMessage(
        'You have already reviewed this exchange.',
      );
      return;
    }

    setState(() {
      _loading = true;
    });

    try {
      await _supabase.from('reviews').insert({
        'reviewer_id': currentUser.id,
        'reviewed_user_id':
            widget.reviewedUserId,
        'connection_id':
            widget.connectionId,
        'rating': _rating,
        'review_text':
            _reviewController.text.trim().isEmpty
                ? null
                : _reviewController.text.trim(),
      });

      if (!mounted) return;

      setState(() {
        _loading = false;
        _alreadyReviewed = true;
      });

      await showDialog<void>(
        context: context,
        builder: (context) {
          return AlertDialog(
            backgroundColor:
                SkillXColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(24),
            ),
            title: const Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: SkillXColors.green,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Review Submitted',
                    style: TextStyle(
                      color: SkillXColors.ink,
                      fontWeight:
                          FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            content: Text(
              'Your review for '
              '${widget.reviewedUserName} '
              'has been saved successfully.',
              style: const TextStyle(
                color:
                    SkillXColors.textSecondary,
                height: 1.5,
              ),
            ),
            actions: [
              ElevatedButton(
                style:
                    ElevatedButton.styleFrom(
                  backgroundColor:
                      SkillXColors.blue,
                  foregroundColor:
                      Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(14),
                  ),
                ),
                onPressed: () =>
                    Navigator.pop(context),
                child:
                    const Text('Done'),
              ),
            ],
          );
        },
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } on PostgrestException catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });

      if (e.code == '23505') {
        setState(() {
          _alreadyReviewed = true;
        });

        _showMessage(
          'You have already reviewed this exchange.',
        );
      } else {
        _showMessage(
          'Unable to submit review: ${e.message}',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });

      _showMessage(
        'Unable to submit review. Please try again.',
      );
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor:
              SkillXColors.ink,
          behavior:
              SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(14),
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

  void _selectRating(int rating) {
    setState(() {
      _rating = rating;
    });
  }

  String _ratingText() {
    switch (_rating) {
      case 1:
        return 'Poor';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      case 4:
        return 'Very Good';
      case 5:
        return 'Excellent';
      default:
        return 'Tap a star to rate';
    }
  }

  @override
  Widget build(BuildContext context) {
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
          'Rate & Review',
          style: SkillXTypography.headlineSmall.copyWith(
            color: SkillXColors.ink,
            fontSize: 21,
            fontWeight:
                FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: _checkingReview
            ? const SkillXLoadingList(count: 3)
            : SingleChildScrollView(
                padding:
                    const EdgeInsets.fromLTRB(
                  18,
                  8,
                  18,
                  30,
                ),
                child: _alreadyReviewed
                    ? _buildAlreadyReviewed()
                    : _buildReviewForm(),
              ),
      ),
    );
  }

  Widget _buildReviewForm() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Reveal(
          delay: Duration.zero,
          child: _buildPartnerHeader(),
        ),

        const SizedBox(height: 26),

        Reveal(
          delay: const Duration(milliseconds: 80),
          child: Text(
            'How was your exchange?',
            style: SkillXTypography.titleMedium.copyWith(
              fontSize: 23,
              fontWeight:
                  FontWeight.w700,
              color: SkillXColors.ink,
            ),
          ),
        ),

        const SizedBox(height: 8),

        Reveal(
          delay: const Duration(milliseconds: 120),
          child: Text(
            'Your feedback helps other students build better '
            'skill exchange connections.',
            style: SkillXTypography.bodyMedium.copyWith(
              fontSize: 14,
              height: 1.5,
              color: SkillXColors.textSecondary,
            ),
          ),
        ),

        const SizedBox(height: 25),

        Reveal(
          delay: const Duration(milliseconds: 160),
          child: _buildRatingSection(),
        ),

        const SizedBox(height: 27),

        Reveal(
          delay: const Duration(milliseconds: 200),
          child: Text(
            'Write a review',
            style: SkillXTypography.titleMedium.copyWith(
              fontSize: 17,
              fontWeight:
                  FontWeight.w700,
              color: SkillXColors.ink,
            ),
          ),
        ),

        const SizedBox(height: 10),

        Reveal(
          delay: const Duration(milliseconds: 240),
          child: Container(
            decoration: BoxDecoration(
              color: SkillXColors.surface,
              borderRadius:
                  BorderRadius.circular(18),
              border: Border.all(
                color: SkillXColors.border,
              ),
            ),
            child: TextField(
              controller:
                  _reviewController,
              maxLines: 5,
              maxLength: 500,
              textCapitalization:
                  TextCapitalization.sentences,
              style: const TextStyle(
                color: SkillXColors.ink,
                fontSize: 14,
              ),
              decoration:
                  const InputDecoration(
                hintText:
                    'Share your experience with this skill exchange...',
                hintStyle: TextStyle(
                  color:
                      SkillXColors.textTertiary,
                ),
                alignLabelWithHint:
                    true,
                filled: true,
                fillColor:
                    Colors.transparent,
                border:
                    InputBorder.none,
                enabledBorder:
                    InputBorder.none,
                focusedBorder:
                    InputBorder.none,
                contentPadding:
                    EdgeInsets.all(16),
              ),
            ),
          ),
        ),

        const SizedBox(height: 20),

        _buildSubmitButton(),

        const SizedBox(height: 13),

        const Center(
          child: Text(
            'You can submit one review for each completed exchange.',
            textAlign:
                TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: SkillXColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPartnerHeader() {
    return SkillXCard(
      padding:
          const EdgeInsets.all(20),
      child: Row(
        children: [
          SkillXAvatar(
            name: widget.reviewedUserName,
            radius: 30,
            gradient: SkillXColors.gradientPurplePink,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Reviewing your exchange with',
                  style: SkillXTypography.labelMedium.copyWith(
                    fontSize: 13,
                    color:
                        SkillXColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  widget.reviewedUserName,
                  style:
                      SkillXTypography.titleLarge.copyWith(
                    fontSize: 19,
                    fontWeight:
                        FontWeight.w700,
                    color:
                        SkillXColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRatingSection() {
    return SkillXCard(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 23,
      ),
      child: Column(
        children: [
          Text(
            'Your Rating',
            style: SkillXTypography.titleMedium.copyWith(
              fontSize: 16,
              fontWeight:
                  FontWeight.w700,
              color: SkillXColors.ink,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment:
                MainAxisAlignment.center,
            children:
                List.generate(
              5,
              (index) {
                final starNumber =
                    index + 1;

                return PressScale(
                  onTap: () =>
                      _selectRating(
                    starNumber,
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(
                      horizontal: 3,
                    ),
                    child: Icon(
                      starNumber <=
                              _rating
                          ? Icons
                              .star_rounded
                          : Icons
                              .star_outline_rounded,
                      size: 42,
                      color:
                          SkillXColors.orange,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 7),
          AnimatedSwitcher(
            duration:
                const Duration(
              milliseconds: 180,
            ),
            child: Text(
              _ratingText(),
              key: ValueKey(
                _rating,
              ),
              style: TextStyle(
                fontSize: 15,
                fontWeight:
                    FontWeight.w700,
                color: _rating == 0
                    ? SkillXColors.textSecondary
                    : SkillXColors.orange,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      child: SkillXButton(
        onPressed:
            _loading
                ? null
                : _submitReview,
        type: SkillXButtonType.gradient,
        loading: _loading,
        child: Row(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.send_rounded,
              size: 20,
              color: Colors.white,
            ),
            const SizedBox(width: 8),
            Text(
              _loading
                  ? 'Submitting...'
                  : 'Submit Review',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlreadyReviewed() {
    return Column(
      children: [
        const SizedBox(height: 55),
        Container(
          width: 92,
          height: 92,
          decoration:
              BoxDecoration(
            gradient: SkillXColors.linear(
              SkillXColors.gradientGreenCyan,
            ),
            shape: BoxShape.circle,
          ),
          alignment:
              Alignment.center,
          child: const Icon(
            Icons
                .check_circle_rounded,
            size: 66,
            color:
                Colors.white,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Already Reviewed',
          style: SkillXTypography.titleMedium.copyWith(
            fontSize: 25,
            fontWeight:
                FontWeight.w700,
            color: SkillXColors.ink,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'You have already submitted a review for your '
          'exchange with ${widget.reviewedUserName}.',
          textAlign:
              TextAlign.center,
          style: SkillXTypography.bodyMedium.copyWith(
            fontSize: 15,
            height: 1.5,
            color: SkillXColors.textSecondary,
          ),
        ),
        const SizedBox(height: 30),
        SizedBox(
          width: double.infinity,
          child: SkillXButton(
            onPressed: () =>
                Navigator.pop(context),
            type: SkillXButtonType.primary,
            child: const Text(
              'Back to Exchange',
            ),
          ),
        ),
      ],
    );
  }
}