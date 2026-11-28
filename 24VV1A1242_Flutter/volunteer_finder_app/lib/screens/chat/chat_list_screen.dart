import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/app_avatar.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/adaptive_shell.dart';

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;
    if (user == null) return const SizedBox.shrink();

    final chats = state.chats.chatsForUser(user.uid);

    if (chats.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Messages')),
        body: const WorkspaceCanvas(
          tone: WorkspaceTone.messages,
          child: EmptyState(
            icon: Icons.chat_bubble_outline,
            title: 'No Conversations',
            message:
                'Your conversations will appear here after a session is accepted.',
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Messages')),
      body: WorkspaceCanvas(
        tone: WorkspaceTone.messages,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: chats.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
          final chat = chats[index];
          final otherUserId = chat.requesterId == user.uid
              ? chat.volunteerId
              : chat.requesterId;
          final otherName = _nameFor(state, otherUserId);
          final otherAvatar = _avatarFor(state, otherUserId);
          final last = state.chats.lastMessageFor(chat.chatId);

          return ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            leading: AppAvatar(
              name: otherName,
              avatar: otherAvatar,
              radius: 26,
            ),
            title: Text(
              otherName,
              style: const TextStyle(fontWeight: FontWeight.w700),
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              last?.text ?? 'No messages yet',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: last != null
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        Helpers.compactDate(last.timestamp),
                        style: TextStyle(
                          fontSize: 11.5,
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  )
                : null,
            onTap: () =>
                Navigator.of(context).pushNamed('/chat', arguments: chat.chatId),
          );
          },
        ),
      ),
    );
  }

  String _nameFor(AppState state, String uid) {
    final user = state.users.getUser(uid);
    return user?.name ?? 'User';
  }

  String _avatarFor(AppState state, String uid) {
    final user = state.users.getUser(uid);
    return user?.avatar ?? '';
  }
}