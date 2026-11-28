import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class SendExchangeRequestScreen extends StatefulWidget {
  final String receiverId;
  final String receiverName;
  final int skillToLearnId;
  final String skillToLearn;

  const SendExchangeRequestScreen({
    super.key,
    required this.receiverId,
    required this.receiverName,
    required this.skillToLearnId,
    required this.skillToLearn,
  });

  @override
  State<SendExchangeRequestScreen> createState() =>
      _SendExchangeRequestScreenState();
}

class _SendExchangeRequestScreenState
    extends State<SendExchangeRequestScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  final TextEditingController _messageController =
      TextEditingController();

  List<Map<String, dynamic>> _teachingSkills = [];

  List<_SkillOption> _skillOptions = [];

  int? _selectedSkillId;

  bool _isLoading = true;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _loadTeachingSkills();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  // ============================================================
  // LOAD CURRENT USER'S TEACHING SKILLS
  // ============================================================

  Future<void> _loadTeachingSkills() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'Please login again.',
        isError: true,
      );

      return;
    }

    try {
      // --------------------------------------------------------
      // STEP 1:
      // Get the current user's teaching skill IDs.
      // --------------------------------------------------------

      final userSkillRows = await _supabase
          .from('user_skills')
          .select('skill_id')
          .eq('user_id', user.id)
          .eq('skill_type', 'teach');

      final skillIds = <int>[];

      for (final row in userSkillRows) {
        final skillId = _toInt(row['skill_id']);

        if (skillId != null && !skillIds.contains(skillId)) {
          skillIds.add(skillId);
        }
      }

      if (skillIds.isEmpty) {
        if (!mounted) return;

        setState(() {
          _teachingSkills = [];
          _skillOptions = [];
          _selectedSkillId = null;
          _isLoading = false;
        });

        return;
      }

      // --------------------------------------------------------
      // STEP 2:
      // Get the actual skill names.
      // --------------------------------------------------------

      final skillRows = await _supabase
          .from('skills')
          .select('id, name, description')
          .inFilter('id', skillIds)
          .order('name');

      final skills = <Map<String, dynamic>>[];

      for (final row in skillRows) {
        final skillId = _toInt(row['id']);

        if (skillId == null) {
          continue;
        }

        skills.add({
          'skill_id': skillId,
          'skill_name': row['name']?.toString() ?? 'Skill',
          'description': row['description']?.toString() ?? '',
        });
      }

      final options = skills.map((skill) {
        return _SkillOption(
          _toInt(skill['skill_id']) ?? 0,
          skill['skill_name']?.toString() ?? 'Skill',
        );
      }).toList();

      if (!mounted) return;

      setState(() {
        _teachingSkills = skills;
        _skillOptions = options;

        if (skills.isNotEmpty) {
          _selectedSkillId = _toInt(
            skills.first['skill_id'],
          );
        }

        _isLoading = false;
      });
    } catch (e) {
      debugPrint(
        'Load teaching skills error: $e',
      );

      if (!mounted) return;

      setState(() {
        _teachingSkills = [];
        _skillOptions = [];
        _selectedSkillId = null;
        _isLoading = false;
      });

      _showMessage(
        'Failed to load your teaching skills.',
        isError: true,
      );
    }
  }

  // ============================================================
  // SEND EXCHANGE REQUEST
  // ============================================================

  Future<void> _sendRequest() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      _showMessage(
        'Please login again.',
        isError: true,
      );
      return;
    }

    if (_selectedSkillId == null) {
      _showMessage(
        'Please select a skill you can teach.',
        isError: true,
      );
      return;
    }

    if (user.id == widget.receiverId) {
      _showMessage(
        'You cannot send a request to yourself.',
        isError: true,
      );
      return;
    }

    final message = _messageController.text.trim();

    setState(() {
      _isSending = true;
    });

    try {
      // --------------------------------------------------------
      // CHECK EXISTING PENDING REQUEST
      // --------------------------------------------------------

      final existing = await _supabase
          .from('exchange_requests')
          .select('id')
          .eq('sender_id', user.id)
          .eq('receiver_id', widget.receiverId)
          .eq('status', 'pending')
          .maybeSingle();

      if (existing != null) {
        if (!mounted) return;

        setState(() {
          _isSending = false;
        });

        _showMessage(
          'You already have a pending request with '
          '${widget.receiverName}.',
          isError: true,
        );

        return;
      }

      // --------------------------------------------------------
      // VERIFY THAT THE SELECTED SKILL REALLY BELONGS TO
      // THE CURRENT USER AS A TEACHING SKILL.
      // --------------------------------------------------------

      final teachingSkill = await _supabase
          .from('user_skills')
          .select('id')
          .eq('user_id', user.id)
          .eq('skill_id', _selectedSkillId!)
          .eq('skill_type', 'teach')
          .maybeSingle();

      if (teachingSkill == null) {
        if (!mounted) return;

        setState(() {
          _isSending = false;
        });

        _showMessage(
          'Selected teaching skill is no longer available.',
          isError: true,
        );

        return;
      }

      // --------------------------------------------------------
      // INSERT REAL EXCHANGE REQUEST
      //
      // skill_id:
      //   Skill the sender wants to learn.
      //
      // skill_to_teach_id:
      //   Skill the sender can teach in exchange.
      // --------------------------------------------------------

      await _supabase
          .from('exchange_requests')
          .insert({
        'sender_id': user.id,
        'receiver_id': widget.receiverId,
        'skill_id': widget.skillToLearnId,
        'skill_to_teach_id': _selectedSkillId,
        'message': message.isEmpty ? null : message,
        'status': 'pending',
      });

      // The notification is generated by the database trigger.
      //
      // Receiver:
      //   notifications.user_id = receiver_id

      if (!mounted) return;

      setState(() {
        _isSending = false;
      });

      // --------------------------------------------------------
      // SUCCESS DIALOG
      // --------------------------------------------------------

      await showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            backgroundColor: SkillXColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: SkillXColors.linear(
                        SkillXColors.gradientBluePurple),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.check_circle_outline_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Request Sent',
                    style: SkillXTypography.titleLarge
                        .copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            content: Text(
              'Your exchange request has been sent to '
              '${widget.receiverName}.',
              style: SkillXTypography.bodyMedium.copyWith(
                color: SkillXColors.textSecondary,
                height: 1.45,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text(
                  'OK',
                  style: TextStyle(
                    color: SkillXColors.blue,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          );
        },
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      debugPrint(
        'Send exchange request error: $e',
      );

      if (!mounted) return;

      setState(() {
        _isSending = false;
      });

      _showMessage(
        'Failed to send request: $e',
        isError: true,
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
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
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
          'Send Exchange Request',
          style: SkillXTypography.titleLarge
              .copyWith(fontWeight: FontWeight.w800),
        ),
      ),
      body: _isLoading
          ? const SkillXLoadingList()
          : _buildBody(),
    );
  }

  // ============================================================
  // BODY
  // ============================================================

  Widget _buildBody() {
    if (_teachingSkills.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SkillXEmptyState(
            icon: Icons.school_outlined,
            title: 'No teaching skills added',
            message:
                'Add at least one skill you can teach before '
                'sending an exchange request.',
            iconGradient: SkillXColors.gradientBluePurple,
          ),
        ),
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          20,
          10,
          20,
          30,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Reveal(child: _buildSummaryCard()),

            const SizedBox(height: 22),

            _sectionTitle(
              Icons.auto_stories_outlined,
              'What can you teach?',
              SkillXColors.gradientBluePurple,
            ),

            const SizedBox(height: 10),

            _skillCard(
              child: SkillXDropdown<_SkillOption>(
                items: _skillOptions,
                hint: 'Select your teaching skill',
                value: _skillOptions
                    .where(
                      (option) =>
                          option.id == _selectedSkillId,
                    )
                    .firstOrNull,
                icon: Icons.school_outlined,
                enabled: !_isSending,
                onChanged: (value) {
                  setState(() {
                    _selectedSkillId = value?.id;
                  });
                },
              ),
            ),

            const SizedBox(height: 22),

            _sectionTitle(
              Icons.chat_bubble_outline_rounded,
              'Message',
              SkillXColors.gradientPurplePink,
            ),

            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: SkillXColors.surface,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: SkillXColors.border,
                ),
              ),
              child: TextField(
                controller: _messageController,
                maxLines: 5,
                maxLength: 500,
                enabled: !_isSending,
                cursorColor: SkillXColors.blue,
                style: SkillXTypography.bodyMedium.copyWith(
                  color: SkillXColors.textPrimary,
                  fontSize: 13.5,
                ),
                decoration: InputDecoration(
                  hintText:
                      'Introduce yourself and explain why you '
                      'would like to exchange skills...',
                  hintStyle:
                      SkillXTypography.bodyMedium.copyWith(
                    color: SkillXColors.textTertiary,
                    height: 1.4,
                  ),
                  counterStyle:
                      SkillXTypography.bodySmall.copyWith(
                    color: SkillXColors.textTertiary,
                  ),
                  border: InputBorder.none,
                ),
              ),
            ),

            const SizedBox(height: 24),

            SkillXButton(
              onPressed: _isSending ? null : _sendRequest,
              type: SkillXButtonType.gradient,
              gradient: SkillXColors.gradientBluePurple,
              loading: _isSending,
              height: 52,
              radius: 14,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.send_rounded,
                    size: 19,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _isSending ? 'Sending...' : 'Send Request',
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: SkillXColors.surfaceSoft,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Row(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: SkillXColors.cyan,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Choose a skill you can teach in exchange '
                      'for learning ${widget.skillToLearn}.',
                      style: SkillXTypography.bodySmall.copyWith(
                        fontSize: 12,
                        height: 1.4,
                        color: SkillXColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // SKILL PICKER CARD WRAPPER
  // ============================================================

  Widget _skillCard({
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: SkillXColors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: SkillXColors.border,
        ),
      ),
      child: child,
    );
  }

  // ============================================================
  // SUMMARY CARD
  // ============================================================

  Widget _buildSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: SkillXColors.linear(
            SkillXColors.gradientBluePurple),
        borderRadius: BorderRadius.circular(19),
        boxShadow: [
          BoxShadow(
            color: SkillXColors.blue.withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius:
                      BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.swap_horiz_rounded,
                  color: Colors.white,
                  size: 23,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Text(
                  'Exchange Request',
                  style: TextStyle(
                    fontFamily: SkillXFonts.display,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                const Text(
                  'You want to learn',
                  style: TextStyle(
                    fontFamily: SkillXFonts.body,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.skillToLearn,
                  style: TextStyle(
                    fontFamily: SkillXFonts.display,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 11),
                Row(
                  children: [
                    const Icon(
                      Icons.arrow_downward_rounded,
                      size: 17,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        'from ${widget.receiverName}',
                        style: const TextStyle(
                          fontFamily: SkillXFonts.body,
                          fontSize: 12.5,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _sectionTitle(
    IconData icon,
    String title,
    List<Color> gradient,
  ) {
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
}

// ============================================================
// SKILL OPTION (display name in dropdown)
// ============================================================

class _SkillOption {
  final int id;
  final String name;

  const _SkillOption(this.id, this.name);

  @override
  String toString() => name;
}