import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class ReportBlockScreen extends StatefulWidget {
  final String userName;
  final String userId;

  const ReportBlockScreen({
    super.key,
    required this.userName,
    required this.userId,
  });

  @override
  State<ReportBlockScreen> createState() =>
      _ReportBlockScreenState();
}

class _ReportBlockScreenState extends State<ReportBlockScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  String? _selectedReason;

  bool _isBlocking = false;
  bool _isReporting = false;
  bool _isBlocked = false;

  final List<String> _reportReasons = [
    'Inappropriate behavior',
    'Spam or unwanted messages',
    'Fake or misleading profile',
    'Harassment or bullying',
    'Scam or suspicious activity',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _checkBlockStatus();
  }

  Future<void> _checkBlockStatus() async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      return;
    }

    if (currentUser.id == widget.userId) {
      return;
    }

    try {
      final result = await _supabase
          .from('blocked_users')
          .select('id')
          .eq('blocker_id', currentUser.id)
          .eq('blocked_user_id', widget.userId)
          .maybeSingle();

      if (!mounted) return;

      setState(() {
        _isBlocked = result != null;
      });
    } catch (_) {
      // Keep the screen usable if the status check fails.
    }
  }

  void _showBlockConfirmation() {
    if (_isBlocked) {
      _showMessage(
        '${widget.userName} is already blocked.',
      );
      return;
    }

    showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: SkillXColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'Block user?',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: SkillXColors.ink,
            ),
          ),
          content: Text(
            'You will no longer receive messages or exchange '
            'requests from ${widget.userName}.',
            style: const TextStyle(
              height: 1.5,
              color: SkillXColors.textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: SkillXColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _blockUser();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: SkillXColors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('Block'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _blockUser() async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      _showMessage(
        'Please login again.',
        isError: true,
      );
      return;
    }

    if (currentUser.id == widget.userId) {
      _showMessage(
        'You cannot block yourself.',
        isError: true,
      );
      return;
    }

    setState(() {
      _isBlocking = true;
    });

    try {
      await _supabase.from('blocked_users').insert({
        'blocker_id': currentUser.id,
        'blocked_user_id': widget.userId,
      });

      if (!mounted) return;

      setState(() {
        _isBlocking = false;
        _isBlocked = true;
      });

      _showMessage(
        '${widget.userName} has been blocked.',
      );

      await Future.delayed(
        const Duration(milliseconds: 500),
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } on PostgrestException catch (e) {
      if (!mounted) return;

      setState(() {
        _isBlocking = false;
      });

      if (e.code == '23505') {
        setState(() {
          _isBlocked = true;
        });

        _showMessage(
          '${widget.userName} is already blocked.',
        );
      } else {
        _showMessage(
          'Unable to block this user: ${e.message}',
          isError: true,
        );
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isBlocking = false;
      });

      _showMessage(
        'Unable to block this user.',
        isError: true,
      );
    }
  }

  Future<void> _submitReport() async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      _showMessage(
        'Please login again.',
        isError: true,
      );
      return;
    }

    if (currentUser.id == widget.userId) {
      _showMessage(
        'You cannot report yourself.',
        isError: true,
      );
      return;
    }

    if (_selectedReason == null) {
      _showMessage(
        'Please select a reason for reporting.',
      );
      return;
    }

    setState(() {
      _isReporting = true;
    });

    try {
      await _supabase.from('reports').insert({
        'reporter_id': currentUser.id,
        'reported_user_id': widget.userId,
        'reason': _selectedReason!,
      });

      if (!mounted) return;

      setState(() {
        _isReporting = false;
      });

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: SkillXColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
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
                    'Report submitted',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: SkillXColors.ink,
                    ),
                  ),
                ),
              ],
            ),
            content: const Text(
              'Thank you for helping keep SkillX safe. '
              'Your report has been saved and can be reviewed.',
              style: TextStyle(
                height: 1.5,
                color: SkillXColors.textSecondary,
              ),
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: SkillXColors.blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('Done'),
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
        _isReporting = false;
      });

      _showMessage(
        'Unable to submit report: ${e.message}',
        isError: true,
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isReporting = false;
      });

      _showMessage(
        'Unable to submit report.',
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
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          backgroundColor:
              isError
                  ? SkillXColors.red
                  : SkillXColors.green,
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
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: SkillXColors.ink,
          ),
        ),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                gradient: SkillXColors.linear(
                  SkillXColors.gradientOrangePink,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.shield_outlined,
                size: 20,
                color: Colors.white,
              ),
            ),
            Text(
              'Report / Block',
              style: SkillXTypography.headlineSmall.copyWith(
                color: SkillXColors.ink,
                fontSize: 21,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            18,
            10,
            18,
            30,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Reveal(
                delay: Duration.zero,
                child: _buildUserHeader(),
              ),
              const SizedBox(height: 28),
              Reveal(
                delay: const Duration(milliseconds: 80),
                child: _buildBlockSection(),
              ),
              const SizedBox(height: 26),
              const Divider(
                height: 1,
                thickness: 1,
                color: SkillXColors.border,
              ),
              const SizedBox(height: 26),
              Reveal(
                delay: const Duration(milliseconds: 160),
                child: _buildReportSection(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserHeader() {
    return SkillXCard(
      padding: const EdgeInsets.symmetric(
        vertical: 24,
        horizontal: 18,
      ),
      child: Column(
        children: [
          SkillXAvatar(
            name: widget.userName,
            radius: 41,
            gradient: SkillXColors.gradientOrangePink,
          ),
          const SizedBox(height: 14),
          Text(
            widget.userName,
            textAlign: TextAlign.center,
            style: SkillXTypography.titleLarge.copyWith(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              color: SkillXColors.ink,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Manage your interaction with this user',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: SkillXColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlockSection() {
    final blocked = _isBlocked;

    return SkillXCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: SkillXColors.linear(
                    SkillXColors.gradientOrangePink,
                  ),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.block_outlined,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Block this user',
                  style: SkillXTypography.titleMedium.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: SkillXColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Blocking prevents this person from contacting you '
            'or sending you exchange requests.',
            style: SkillXTypography.bodyMedium.copyWith(
              fontSize: 14,
              height: 1.5,
              color: SkillXColors.textSecondary,
            ),
          ),
          const SizedBox(height: 17),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed:
                  _isBlocking || blocked
                      ? null
                      : _showBlockConfirmation,
              icon: _isBlocking
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: SkillXColors.red,
                      ),
                    )
                  : Icon(
                      blocked
                          ? Icons.block_rounded
                          : Icons.block_outlined,
                      color: blocked
                          ? SkillXColors.textTertiary
                          : SkillXColors.red,
                    ),
              label: Text(
                _isBlocking
                    ? 'Blocking...'
                    : blocked
                        ? 'User Blocked'
                        : 'Block User',
                style: TextStyle(
                  color: blocked
                      ? SkillXColors.textTertiary
                      : SkillXColors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: blocked
                      ? SkillXColors.borderStrong
                      : SkillXColors.red.withValues(alpha: 0.45),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportSection() {
    return SkillXCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: SkillXColors.linear(
                    SkillXColors.gradientCyanBlue,
                  ),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.flag_outlined,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Report this user',
                  style: SkillXTypography.titleMedium.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: SkillXColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Choose the reason that best describes the problem.',
            style: SkillXTypography.bodyMedium.copyWith(
              fontSize: 14,
              height: 1.5,
              color: SkillXColors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          ..._reportReasons.map(
            (reason) => _buildReasonTile(reason),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SkillXButton(
              onPressed:
                  _isReporting ? null : _submitReport,
              type: SkillXButtonType.gradient,
              loading: _isReporting,
              child: Text(
                _isReporting
                    ? 'Submitting...'
                    : 'Submit Report',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReasonTile(String reason) {
    final selected = _selectedReason == reason;

    return PressScale(
      onTap: () {
        setState(() {
          _selectedReason = reason;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),
        decoration: BoxDecoration(
          color: selected
              ? SkillXColors.blue.withValues(alpha: 0.07)
              : SkillXColors.surfaceSoft,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selected
                ? SkillXColors.blue.withValues(alpha: 0.6)
                : SkillXColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? SkillXColors.blue
                      : SkillXColors.textTertiary,
                  width: 2,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: SkillXColors.blue,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                reason,
                style: SkillXTypography.bodyMedium.copyWith(
                  fontSize: 14,
                  fontWeight: selected
                      ? FontWeight.w700
                      : FontWeight.w600,
                  color: SkillXColors.ink,
                ),
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_rounded,
                size: 20,
                color: SkillXColors.blue,
              ),
          ],
        ),
      ),
    );
  }
}