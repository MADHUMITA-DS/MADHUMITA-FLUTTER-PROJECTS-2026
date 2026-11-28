import 'dart:async';

import 'package:flutter/material.dart';

import 'explore_screen.dart';
import 'public_profile_screen.dart';
import 'send_exchange_request_screen.dart';
import 'services/skillx_ai_service.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

/// ============================================================
/// SKILLX AI — SMART SKILL-DISCOVERY ASSISTANT
///
/// A chat interface in front of the authenticated `skillx-ai`
/// Edge Function. Every recommendation shown here is a REAL
/// SkillX member found from the database — nothing is invented.
///
/// Conversation context stays in memory for the current session
/// only and is forwarded to the Edge Function for intent
/// extraction. No prompt text is ever rendered from the model:
/// the backend returns structured data and this screen renders it.
/// ============================================================

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  static const List<String> _typingStages = [
    'Understanding your goal…',
    'Finding SkillX members…',
    'Preparing recommendations…',
  ];

  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<_ChatTurn> _turns = [];

  Timer? _typingTimer;
  bool _sending = false;

  int _shownCount = 0;

  @override
  void initState() {
    super.initState();
    _turns.add(
      _ChatTurn.ai(
        message:
            "Hi! I'm SkillX AI ✨\n\nTell me what you want to learn and I'll match you with real SkillX members who can teach you.",
      ),
    );
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ============================================================
  // SEND FLOW
  // ============================================================

  void _startTyping() {
    setState(() {
      _sending = true;
      _turns.add(_ChatTurn.typing());
    });

    _typingTimer?.cancel();
    var stage = 0;
    _typingTimer = Timer.periodic(const Duration(milliseconds: 950), (_) {
      if (!mounted) return;
      setState(() {
        if (_turns.isNotEmpty && _turns.last.isTyping) {
          stage = (stage + 1).clamp(0, _typingStages.length - 1);
          _turns[_turns.length - 1] = _turns.last.copyWith(typingStage: stage);
        }
      });
    });
  }

  void _stopTyping() {
    _typingTimer?.cancel();
    _typingTimer = null;
    if (mounted) {
      setState(() {
        _sending = false;
        if (_turns.isNotEmpty && _turns.last.isTyping) {
          _turns.removeLast();
        }
      });
    }
  }

  Future<void> _send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _sending) return;

    setState(() {
      _turns.add(_ChatTurn.user(text));
    });
    _inputController.clear();
    _scrollToBottom();

    final history = _buildHistory();

    _startTyping();

    SkillxAiResponse result;
    try {
      result = await SkillxAiService.ask(
        message: text,
        history: history,
        limit: 5,
        offset: _isShowMoreText(text) ? _shownCount : 0,
      );
    } on SkillxAiException catch (e) {
      _stopTyping();
      if (!mounted) return;
      setState(() {
        _turns.add(_ChatTurn.error(e.friendlyMessage));
      });
      _scrollToBottom();
      return;
    } catch (_) {
      _stopTyping();
      if (!mounted) return;
      setState(() {
        _turns.add(
          _ChatTurn.error('SkillX AI is temporarily unavailable. Please try again.'),
        );
      });
      _scrollToBottom();
      return;
    }

    _stopTyping();
    if (!mounted) return;

    setState(() {
      if (_isShowMoreText(text)) {
        _shownCount += result.recommendations.length;
      } else {
        _shownCount = result.recommendations.length;
      }
      _turns.add(_ChatTurn.aiFromResult(result));
    });

    _scrollToBottom();
  }

  bool _isShowMoreText(String text) {
    final lower = text.toLowerCase();
    return lower.startsWith('show more') || lower.startsWith('see more');
  }

  List<SkillxAiHistoryTurn> _buildHistory() {
    final history = <SkillxAiHistoryTurn>[];
    for (final turn in _turns) {
      if (turn.isTyping || turn.isError) continue;
      history.add(
        SkillxAiHistoryTurn(
          role: turn.isUser ? 'user' : 'assistant',
          message: turn.message,
          skills: turn.response?.resolvedSkills ?? const [],
        ),
      );
    }
    if (history.isNotEmpty && history.last.role == 'user') {
      history.removeLast();
    }
    return history;
  }

  void _showMore() {
    final message = _lastRecommendedSkills.isEmpty
        ? 'Show more SkillX members'
        : 'Show more people who teach those skills';
    _send(message);
  }

  List<String> get _lastRecommendedSkills {
    for (final turn in _turns.reversed) {
      if (!turn.isUser && !turn.isError && (turn.response?.skills.length ?? 0) > 0) {
        return turn.response!.skills;
      }
    }
    return const [];
  }

  void _clearConversation() {
    if (_sending) return;
    setState(() {
      _turns.clear();
      _turns.add(
        _ChatTurn.ai(
          message:
              "Okay, let's start over! Tell me what you want to learn — for example 'I want to learn Java'.",
        ),
      );
      _shownCount = 0;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: SkillXAnim.screen,
        curve: SkillXAnim.soft,
      );
    });
  }

  // ============================================================
  // NAVIGATION
  // ============================================================

  void _openProfile(SkillxAiRecommendation rec) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PublicProfileScreen(
          userId: rec.userId,
          userName: rec.fullName,
          profileImage: rec.profileImage,
          bio: rec.bio,
          college: rec.college,
          department: rec.department,
          yearOfStudy: rec.yearOfStudy,
          teachingSkills: rec.teachingSkills,
          learningSkills: const [],
        ),
      ),
    );
  }

  void _sendRequest(SkillxAiRecommendation rec) {
    final skillId = rec.matchedSkillIds.isEmpty ? null : rec.matchedSkillIds.first;
    if (skillId == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            backgroundColor: SkillXColors.ink,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(14)),
            ),
            content: Text(
              'This member has no selectable teaching skill right now. Open their profile to request an exchange.',
              style: TextStyle(color: Colors.white),
            ),
          ),
        );
      return;
    }

    final skillName = rec.matchedSkills.isNotEmpty
        ? rec.matchedSkills.first
        : rec.teachingSkills.isNotEmpty
            ? rec.teachingSkills.first
            : 'a skill';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SendExchangeRequestScreen(
          receiverId: rec.userId,
          receiverName: rec.fullName,
          skillToLearnId: skillId,
          skillToLearn: skillName,
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final showSuggestions = !_sending &&
        _turns.length <= 1 &&
        !_turns.any((t) => t.isUser);

    return Scaffold(
      backgroundColor: SkillXColors.background,
      appBar: AppBar(
        backgroundColor: SkillXColors.background,
        foregroundColor: SkillXColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: SkillXColors.linear(SkillXColors.gradientPurplePink),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: SkillXColors.purple.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('SkillX AI', style: SkillXTypography.titleMedium.copyWith(fontWeight: FontWeight.w800)),
                Text(
                  'Finds real people to learn from',
                  style: SkillXTypography.labelSmall.copyWith(fontSize: 11),
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (_turns.length > 1)
            PressScale(
              scale: 0.9,
              child: IconButton(
                tooltip: 'Start over',
                onPressed: _clearConversation,
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: SkillXColors.textSecondary,
                ),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => FocusScope.of(context).unfocus(),
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  itemCount: _turns.length,
                  itemBuilder: (context, index) {
                    return _ChatBubble(
                      turn: _turns[index],
                      index: index,
                      onOpenProfile: _openProfile,
                      onSendRequest: _sendRequest,
                      onShowMore: _turns[index].response?.hasMore == true ||
                              (_turns[index].response != null &&
                                  _shownCount < (_turns[index].response?.total ?? 0))
                          ? _showMore
                          : null,
                    );
                  },
                ),
              ),
            ),

            if (showSuggestions)
              _SuggestionsBar(
                onSuggestion: (label) => _send(label),
                onClear: _clearConversation,
              ),

            _InputBar(
              controller: _inputController,
              sending: _sending,
              onSend: () => _send(_inputController.text),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// CHAT TURN MODEL
// ============================================================

class _ChatTurn {
  final bool isUser;
  final bool isError;
  final bool isTyping;
  final String message;
  final SkillxAiResponse? response;
  final int typingStage;

  const _ChatTurn.user(this.message)
      : isUser = true,
        isError = false,
        isTyping = false,
        response = null,
        typingStage = 0;

  const _ChatTurn.ai({required this.message})
      : isUser = false,
        isError = false,
        isTyping = false,
        response = null,
        typingStage = 0;

  _ChatTurn.aiFromResult(SkillxAiResponse this.response)
      : isUser = false,
        isError = false,
        isTyping = false,
        message = response.message,
        typingStage = 0;

  const _ChatTurn.error(this.message)
      : isUser = false,
        isError = true,
        isTyping = false,
        response = null,
        typingStage = 0;

  const _ChatTurn.typing()
      : isUser = false,
        isError = false,
        isTyping = true,
        message = '',
        response = null,
        typingStage = 0;

  _ChatTurn copyWith({int? typingStage}) {
    return _ChatTurn._(
      isUser: isUser,
      isError: isError,
      isTyping: isTyping,
      message: message,
      response: response,
      typingStage: typingStage ?? this.typingStage,
    );
  }

  const _ChatTurn._({
    required this.isUser,
    required this.isError,
    required this.isTyping,
    required this.message,
    required this.response,
    required this.typingStage,
  });

  String get displayMessage =>
      isTyping ? '' : (isUser ? message : (response?.message ?? message));
}

// ============================================================
// CHAT BUBBLE
// ============================================================

class _ChatBubble extends StatelessWidget {
  final _ChatTurn turn;
  final int index;
  final void Function(SkillxAiRecommendation) onOpenProfile;
  final void Function(SkillxAiRecommendation) onSendRequest;
  final VoidCallback? onShowMore;

  const _ChatBubble({
    required this.turn,
    required this.index,
    required this.onOpenProfile,
    required this.onSendRequest,
    this.onShowMore,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = turn.isUser;

    if (turn.isTyping) {
      return _TypingBubble(stage: turn.typingStage);
    }

    if (isUser) {
      return _UserBubble(message: turn.displayMessage, index: index);
    }

    return _AiTurn(
      turn: turn,
      index: index,
      onOpenProfile: onOpenProfile,
      onSendRequest: onSendRequest,
      onShowMore: onShowMore,
    );
  }
}

class _UserBubble extends StatelessWidget {
  final String message;
  final int index;

  const _UserBubble({required this.message, required this.index});

  @override
  Widget build(BuildContext context) {
    return Reveal(
      delay: Duration(milliseconds: (index % 4) * 30),
      offset: const Offset(0, 10),
      duration: SkillXAnim.quick,
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 300),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
          decoration: BoxDecoration(
            gradient: SkillXColors.linear(SkillXColors.gradientBluePurple),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(17),
              topRight: Radius.circular(17),
              bottomLeft: Radius.circular(17),
              bottomRight: Radius.circular(4),
            ),
            boxShadow: [
              BoxShadow(
                color: SkillXColors.blue.withValues(alpha: 0.22),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Text(
            message,
            style: SkillXTypography.bodyMedium.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _TypingBubble extends StatefulWidget {
  final int stage;

  const _TypingBubble({required this.stage});

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble>
    with SingleTickerProviderStateMixin {
  static const List<String> _labels = [
    'Understanding your goal…',
    'Finding SkillX members…',
    'Preparing recommendations…',
  ];

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = _labels[widget.stage.clamp(0, _labels.length - 1)];

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        decoration: BoxDecoration(
          color: SkillXColors.surface,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: SkillXColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 34,
              height: 20,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(3, (i) {
                      final phase = (_controller.value * 3 + i) % 3;
                      return Opacity(
                        opacity: phase < 1
                            ? 0.25 + 0.75 * (1 - phase)
                            : 0.25,
                        child: const _Dot(),
                      );
                    }),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: SkillXTypography.bodySmall.copyWith(
                color: SkillXColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        gradient: SkillXColors.brandLinear(),
        shape: BoxShape.circle,
      ),
    );
  }
}

// ============================================================
// AI TURN (message + recommendation cards)
// ============================================================

class _AiTurn extends StatelessWidget {
  final _ChatTurn turn;
  final int index;
  final void Function(SkillxAiRecommendation) onOpenProfile;
  final void Function(SkillxAiRecommendation) onSendRequest;
  final VoidCallback? onShowMore;

  const _AiTurn({
    required this.turn,
    required this.index,
    required this.onOpenProfile,
    required this.onSendRequest,
    this.onShowMore,
  });

  @override
  Widget build(BuildContext context) {
    final response = turn.response;
    final recommendations = response?.recommendations ?? const [];

    return Reveal(
      delay: Duration(milliseconds: (index % 4) * 40),
      offset: const Offset(0, 12),
      duration: SkillXAnim.screen,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              constraints: const BoxConstraints(maxWidth: 320),
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
              decoration: BoxDecoration(
                color: SkillXColors.surface,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: SkillXColors.border),
                boxShadow: [
                  BoxShadow(
                    color: SkillXColors.ink.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 15,
                      color: SkillXColors.purple,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      turn.isError ? turn.message : (turn.displayMessage),
                      style: SkillXTypography.bodyMedium.copyWith(
                        color: turn.isError ? SkillXColors.red : SkillXColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (recommendations.isNotEmpty) ...[
              for (var i = 0; i < recommendations.length; i++)
                _RecommendationCard(
                  recommendation: recommendations[i],
                  index: i,
                  onOpenProfile: () => onOpenProfile(recommendations[i]),
                  onSendRequest: () => onSendRequest(recommendations[i]),
                ),
              if (onShowMore != null)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2, bottom: 12),
                    child: SkillXTextButton(
                      label: 'Show more people',
                      onPressed: onShowMore,
                    ),
                  ),
                ),
            ],

            if (turn.isError || (recommendations.isEmpty && response != null))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    const SizedBox(width: 8),
                    SkillXTextButton(
                      label: 'Search another skill',
                      onPressed: () {
                        SkillXAiRecovery.openRecovery(context);
                      },
                    ),
                    const SizedBox(width: 4),
                    SkillXTextButton(
                      label: 'Browse explore',
                      color: SkillXColors.purple,
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ExploreScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Small helper so recovery actions can trigger a fresh start
/// from anywhere inside the bubble tree.
abstract final class SkillXAiRecovery {
  static void openRecovery(BuildContext context) {
    final state = context.findAncestorStateOfType<_AiAssistantScreenState>();
    state?._clearConversation();
  }
}

// ============================================================
// RECOMMENDATION CARD
// ============================================================

class _RecommendationCard extends StatelessWidget {
  final SkillxAiRecommendation recommendation;
  final int index;
  final VoidCallback onOpenProfile;
  final VoidCallback onSendRequest;

  const _RecommendationCard({
    required this.recommendation,
    required this.index,
    required this.onOpenProfile,
    required this.onSendRequest,
  });

  @override
  Widget build(BuildContext context) {
    final rec = recommendation;
    final hasSkillId = rec.matchedSkillIds.isNotEmpty;

    return Reveal(
      delay: Duration(milliseconds: index * 70),
      offset: const Offset(0, 16),
      duration: SkillXAnim.screen,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: SkillXColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: SkillXColors.border),
          boxShadow: [
            BoxShadow(
              color: SkillXColors.ink.withValues(alpha: 0.05),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SkillXAvatar(
                  url: rec.profileImage,
                  name: rec.fullName,
                  radius: 23,
                  ring: true,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rec.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SkillXTypography.titleMedium.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _subtitle(rec),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SkillXTypography.labelSmall.copyWith(
                          fontSize: 11,
                          color: SkillXColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (rec.hasRating)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: SkillXColors.yellow.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 14,
                          color: SkillXColors.orange,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          rec.averageRating.toStringAsFixed(1),
                          style: SkillXTypography.labelMedium.copyWith(
                            fontSize: 11.5,
                            color: SkillXColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),

            if (rec.matchedSkills.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: rec.matchedSkills.map((skill) {
                  return SkillChip(
                    label: skill,
                    compact: true,
                    color: SkillXColors.blue,
                    selected: true,
                  );
                }).toList(),
              ),
            ],

            if (rec.reason.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                decoration: BoxDecoration(
                  color: SkillXColors.surfaceSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.insights_rounded,
                      size: 15,
                      color: SkillXColors.purple,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        rec.reason,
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

            if (rec.teachingSkills.isNotEmpty) ...[
              const SizedBox(height: 11),
              Text(
                'Teaches ${_teachingPreview(rec.teachingSkills)}',
                style: SkillXTypography.labelSmall.copyWith(
                  fontSize: 10.5,
                  letterSpacing: 0.4,
                  color: SkillXColors.textTertiary,
                ),
              ),
            ],

            const SizedBox(height: 13),

            Row(
              children: [
                Expanded(
                  child: SkillXButton(
                    onPressed: onOpenProfile,
                    type: SkillXButtonType.outline,
                    height: 42,
                    child: const Text('View Profile'),
                  ),
                ),
                const SizedBox(width: 10),
                if (hasSkillId)
                  Expanded(
                    child: SkillXButton(
                      onPressed: onSendRequest,
                      type: SkillXButtonType.gradient,
                      gradient: SkillXColors.gradientPurplePink,
                      height: 42,
                      child: const Text('Request Exchange'),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _subtitle(SkillxAiRecommendation rec) {
    final parts = <String>[
      if (rec.college.isNotEmpty) rec.college,
      if (rec.department.isNotEmpty) rec.department,
      if (rec.yearOfStudy.isNotEmpty) rec.yearOfStudy,
    ];
    return parts.join(' · ');
  }

  String _teachingPreview(List<String> skills) {
    if (skills.isEmpty) return '';
    if (skills.length <= 3) return skills.join(', ');
    return '${skills.take(3).join(', ')} +${skills.length - 3} more';
  }
}

// ============================================================
// SUGGESTIONS
// ============================================================

class _SuggestionsBar extends StatelessWidget {
  final ValueChanged<String> onSuggestion;
  final VoidCallback onClear;

  const _SuggestionsBar({
    required this.onSuggestion,
    required this.onClear,
  });

  static const List<(String, IconData)> _suggestions = [
    ('Learn Java', Icons.code_rounded),
    ('Learn DSA', Icons.functions_rounded),
    ('Learn Flutter', Icons.phone_iphone_rounded),
    ('Learn Web Development', Icons.web_rounded),
    ('Find a mentor for placements', Icons.work_outline_rounded),
    ('Learn for building projects', Icons.rocket_launch_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: SkillXColors.surface,
        border: Border(
          top: BorderSide(color: SkillXColors.border.withValues(alpha: 0.7)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Try asking for…',
                style: SkillXTypography.labelSmall.copyWith(
                  color: SkillXColors.textSecondary,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: onClear,
                child: Text(
                  'Start over',
                  style: SkillXTypography.labelSmall.copyWith(
                    color: SkillXColors.purple,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _suggestions.map((suggestion) {
              return SkillChip(
                label: suggestion.$1,
                icon: suggestion.$2,
                color: SkillXColors.purple,
                onTap: () => onSuggestion(suggestion.$1),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// INPUT BAR
// ============================================================

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  const _InputBar({
    required this.controller,
    required this.sending,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        color: SkillXColors.surface,
        border: Border(
          top: BorderSide(color: SkillXColors.border.withValues(alpha: 0.7)),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 46),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
              decoration: BoxDecoration(
                color: SkillXColors.surfaceSoft,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: SkillXColors.border),
              ),
              child: TextField(
                controller: controller,
                enabled: !sending,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.send,
                onSubmitted: sending ? null : (_) => onSend(),
                style: SkillXTypography.bodyMedium.copyWith(
                  color: SkillXColors.textPrimary,
                ),
                cursorColor: SkillXColors.blue,
                decoration: InputDecoration(
                  hintText: 'Ask SkillX AI…',
                  hintStyle: SkillXTypography.bodyMedium.copyWith(
                    color: SkillXColors.textTertiary,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          PressScale(
            scale: 0.9,
            onTap: sending ? null : onSend,
            child: AnimatedContainer(
              duration: SkillXAnim.quick,
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: SkillXColors.linear(SkillXColors.gradientPurplePink),
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: SkillXColors.purple.withValues(
                      alpha: sending ? 0.1 : 0.3,
                    ),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: sending
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                        strokeWidth: 2.6,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Icon(
                      Icons.arrow_upward_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}