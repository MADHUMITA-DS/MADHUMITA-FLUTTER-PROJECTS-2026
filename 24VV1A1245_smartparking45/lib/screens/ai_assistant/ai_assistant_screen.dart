import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/chat_message.dart';
import '../../services/ai_service.dart';
import '../../services/parking_service.dart';
import '../../utils/constants.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  late final AIService _aiService;
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<ChatMessage> _messages = [];
  bool _isTyping = false;
  int _messageCounter = 0;

  static const List<String> _suggestedQuestions = [
    'Find the best parking for me',
    'Which parking is cheapest?',
    'Which parking is closest to me?',
    'Which parking has the most empty slots?',
    'How much does parking cost?',
  ];

  @override
  void initState() {
    super.initState();
    _aiService = AIService(
      engine: LocalAiEngine(parkingService: context.read<ParkingService>()),
    );
    _sendGreeting();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendGreeting() async {
    final reply = await _aiService.getRecommendation();
    if (!mounted) return;
    setState(() {
      _messages = [
        ChatMessage(
          id: 'm${_messageCounter++}',
          content: 'Hi! I\'m your parking assistant. Based on live availability, '
              '$reply',
          isUser: false,
          timestamp: DateTime.now(),
        ),
      ];
    });
  }

  Future<void> _send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _controller.clear();

    setState(() {
      _messages.add(
        ChatMessage(
          id: 'm${_messageCounter++}',
          content: trimmed,
          isUser: true,
          timestamp: DateTime.now(),
        ),
      );
      _isTyping = true;
    });
    _scrollToBottom();

    final reply = await _aiService.respondToMessage(trimmed);
    if (!mounted) return;
    setState(() {
      _messages.add(
        ChatMessage(
          id: 'm${_messageCounter++}',
          content: reply,
          isUser: false,
          timestamp: DateTime.now(),
        ),
      );
      _isTyping = false;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: Colors.white,
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 18,
                color: AppColors.primary,
              ),
            ),
            SizedBox(width: 10),
            Text(AppStrings.aiAssistant),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(AppNumbers.paddingMedium),
              itemCount: _messages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _messages.length) {
                  return const _TypingBubble();
                }
                final message = _messages[index];
                return _MessageBubble(message: message);
              },
            ),
          ),
          if (_messages.isEmpty)
            _SuggestedQuestions(
              questions: _suggestedQuestions,
              onTap: _send,
            ),
          _InputBar(controller: _controller, onSend: _send),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;

  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final maxWidth = MediaQuery.of(context).size.width * 0.75;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(
          horizontal: AppNumbers.paddingMedium,
          vertical: 12,
        ),
        constraints: BoxConstraints(maxWidth: maxWidth),
        decoration: BoxDecoration(
          color: isUser ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(AppNumbers.radiusMedium),
            topRight: const Radius.circular(AppNumbers.radiusMedium),
            bottomLeft: Radius.circular(
              isUser ? AppNumbers.radiusMedium : AppNumbers.radiusSmall,
            ),
            bottomRight: Radius.circular(
              isUser ? AppNumbers.radiusSmall : AppNumbers.radiusMedium,
            ),
          ),
          border: isUser ? null : Border.all(color: AppColors.divider),
          boxShadow: isUser
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withAlpha(8),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Text(
          message.content,
          style: TextStyle(
            fontSize: 15,
            height: 1.4,
            color: isUser ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(AppNumbers.paddingMedium),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppNumbers.radiusMedium),
          border: Border.all(color: AppColors.divider),
        ),
        child: const _TypingDots(),
      ),
    );
  }
}

class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final phase = (_controller.value * 3 - i) % 1.0;
            final opacity = phase < 0 ? 0.3 : 0.3 + phase * 0.7;
            final size = 6.0 + phase * 3.0;
            return Container(
              width: size,
              height: size,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: AppColors.primary.withAlpha(
                  (opacity.clamp(0.3, 1.0) * 255).round(),
                ),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}

class _SuggestedQuestions extends StatelessWidget {
  final List<String> questions;
  final ValueChanged<String> onTap;

  const _SuggestedQuestions({required this.questions, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppNumbers.paddingMedium,
        0,
        AppNumbers.paddingMedium,
        AppNumbers.paddingSmall,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.suggestedQuestions,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: questions.map((q) {
              return ActionChip(
                avatar: const Icon(
                  Icons.chat_bubble_outline,
                  size: 16,
                  color: AppColors.primary,
                ),
                label: Text(q),
                labelStyle: const TextStyle(
                  fontSize: 13,
                  color: AppColors.primary,
                ),
                backgroundColor: AppColors.primaryLight.withAlpha(50),
                side: BorderSide.none,
                onPressed: () => onTap(q),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onSend;

  const _InputBar({required this.controller, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppNumbers.paddingMedium,
          AppNumbers.paddingSmall,
          AppNumbers.paddingSmall,
          AppNumbers.paddingMedium,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.divider)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                textInputAction: TextInputAction.send,
                onSubmitted: onSend,
                decoration: const InputDecoration(
                  hintText: AppStrings.askAnything,
                  hintStyle: TextStyle(color: AppColors.textHint),
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(
                      Radius.circular(AppNumbers.radiusLarge),
                    ),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: AppNumbers.paddingMedium,
                    vertical: 10,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: () => onSend(controller.text),
              icon: const Icon(Icons.send_rounded),
              color: Colors.white,
            ),
          ],
        ),
      ),
    );
  }
}