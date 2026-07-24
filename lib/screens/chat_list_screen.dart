import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../core/theme.dart';
import '../core/demo_data.dart';
import '../models/models.dart';
import '../supabase_config.dart';
import '../widgets/glass_widgets.dart';
import 'chat_room_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  bool _isLoading = true;
  List<ChatConversation> _conversations = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  Future<void> _loadConversations() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      if (SupabaseConfig.useDemoMode.value) {
        final me = DemoData.currentUser.value!;
        final others = DemoData.profiles
            .where((p) => p.id != me.id)
            .toList();

        _conversations = others.map((other) {
          return ChatConversation(
            id: 'demo-conv-${other.id}',
            type: 'direct',
            updatedAt: DateTime.now().subtract(Duration(minutes: others.indexOf(other) * 15)),
            otherUserId: other.id,
            otherUserName: other.fullName,
            otherUserAvatarUrl: other.avatarUrl,
            lastMessage: _demoLastMessage(others.indexOf(other)),
            lastSenderName: other.fullName,
            lastMessageAt: DateTime.now().subtract(Duration(minutes: others.indexOf(other) * 15)),
          );
        }).toList();
      } else {
        final client = SupabaseConfig.client;
        final me = DemoData.currentUser.value!;

        final convRows = await client
            .from('conversation_with_last_message')
            .select()
            .order('last_message_at', ascending: false);

        final participantRows = await client
            .from('conversation_participants')
            .select('conversation_id, profile_id, profiles(id, full_name, avatar_url)')
            .neq('profile_id', me.id);

        final participantMap = <String, Map<String, dynamic>>{};
        for (final row in participantRows as List) {
          final convId = row['conversation_id'] as String;
          if (!participantMap.containsKey(convId)) {
            participantMap[convId] = row['profiles'] as Map<String, dynamic>;
          }
        }

        _conversations = (convRows as List).map((row) {
          final conv = ChatConversation.fromJson(row as Map<String, dynamic>);
          final other = participantMap[conv.id];
          return ChatConversation(
            id: conv.id,
            type: conv.type,
            name: conv.name,
            avatarUrl: conv.avatarUrl,
            lastMessage: conv.lastMessage,
            lastSenderName: conv.lastSenderName,
            lastMessageAt: conv.lastMessageAt,
            updatedAt: conv.updatedAt,
            otherUserId: other?['id'] as String?,
            otherUserName: other?['full_name'] as String?,
            otherUserAvatarUrl: other?['avatar_url'] as String?,
          );
        }).toList();
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteConversation(String conversationId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1D2E),
        title: const Text('Delete Conversation?', style: TextStyle(color: Colors.white)),
        content: const Text('This will remove the chat from your list.', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );

    if (confirm != true) return;

    if (SupabaseConfig.useDemoMode.value) {
      setState(() {
        _conversations.removeWhere((c) => c.id == conversationId);
      });
    } else {
      try {
        // Mark all messages as deleted for this user context (or actually delete if preferred)
        await SupabaseConfig.client
            .from('messages')
            .update({'is_deleted': true})
            .eq('conversation_id', conversationId);
        
        _loadConversations();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  String _demoLastMessage(int index) {
    const msgs = [
      "GG! Ready for tomorrow's match? 🔥",
      "Check the new practice schedule",
      "Can you swap slots with me?",
      "Did you see the new lineup?",
      "Let's warm up at 6PM",
    ];
    return msgs[index % msgs.length];
  }

  Future<void> _openOrCreateChat(UserProfile other) async {
    final me = DemoData.currentUser.value!;
    String convId;

    final isMockUser = other.id.startsWith('plr-') || other.id.startsWith('mgr-') || other.id.startsWith('demo-');

    if (SupabaseConfig.useDemoMode.value || isMockUser) {
      convId = 'demo-conv-${other.id}';
    } else {
      try {
        final result = await SupabaseConfig.client.rpc(
          'get_or_create_direct_conversation',
          params: {'user_a': me.id, 'user_b': other.id},
        );
        convId = result as String;
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
        return;
      }
    }

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatRoomScreen(
          conversationId: convId,
          otherUserName: other.fullName,
          otherUserAvatarUrl: other.avatarUrl,
        ),
      ),
    );
    _loadConversations();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppTheme.darkBg : AppTheme.lightBg;
    final primaryAccent = isDark ? AppTheme.darkAccentCyan : AppTheme.lightAccentBlue;
    final me = DemoData.currentUser.value;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Messages",
                    style: GoogleFonts.poppins(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : AppTheme.lightTextPrimary,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _showNewChatSheet(context),
                    child: Container(
                      width: 42, height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: primaryAccent.withValues(alpha: 0.12),
                        border: Border.all(color: primaryAccent.withValues(alpha: 0.3)),
                      ),
                      child: Icon(Icons.edit_outlined, color: primaryAccent, size: 20),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? _ErrorView(error: _error!, onRetry: _loadConversations)
                      : _conversations.isEmpty
                          ? _EmptyView(primaryAccent: primaryAccent, isDark: isDark, onNewChat: () => _showNewChatSheet(context))
                          : RefreshIndicator(
                              onRefresh: _loadConversations,
                              child: ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                                itemCount: _conversations.length,
                                itemBuilder: (context, i) {
                                  final conv = _conversations[i];
                                  return Dismissible(
                                    key: Key(conv.id),
                                    direction: DismissDirection.endToStart,
                                    background: Container(
                                      alignment: Alignment.centerRight,
                                      padding: const EdgeInsets.only(right: 20),
                                      color: Colors.redAccent,
                                      child: const Icon(Icons.delete, color: Colors.white),
                                    ),
                                    onDismissed: (direction) => _deleteConversation(conv.id),
                                    child: _ConversationTile(
                                      conversation: conv,
                                      currentUserId: me?.id ?? '',
                                      isDark: isDark,
                                      primaryAccent: primaryAccent,
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => ChatRoomScreen(
                                              conversationId: conv.id,
                                              otherUserName: conv.displayName(me?.id ?? ''),
                                              otherUserAvatarUrl: conv.displayAvatar(),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }

  void _showNewChatSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryAccent = isDark ? AppTheme.darkAccentCyan : AppTheme.lightAccentBlue;
    final me = DemoData.currentUser.value!;
    final others = DemoData.profiles.where((p) => p.id != me.id).toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF181D35) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...others.map((other) => ListTile(
                  leading: CircleAvatar(child: Text(other.fullName[0])),
                  title: Text(other.fullName),
                  onTap: () {
                    Navigator.of(context).pop();
                    _openOrCreateChat(other);
                  },
                )),
          ],
        ),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  final ChatConversation conversation;
  final String currentUserId;
  final bool isDark;
  final Color primaryAccent;
  final VoidCallback onTap;

  const _ConversationTile({
    required this.conversation,
    required this.currentUserId,
    required this.isDark,
    required this.primaryAccent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final name = conversation.displayName(currentUserId);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: CircleAvatar(
        radius: 26,
        backgroundImage: conversation.displayAvatar() != null ? NetworkImage(conversation.displayAvatar()!) : null,
        child: conversation.displayAvatar() == null ? Text(name[0]) : null,
      ),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(conversation.lastMessage ?? 'No messages yet', maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final Color primaryAccent;
  final bool isDark;
  final VoidCallback onNewChat;
  const _EmptyView({required this.primaryAccent, required this.isDark, required this.onNewChat});

  @override
  Widget build(BuildContext context) {
    return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey),
      const SizedBox(height: 16),
      const Text("No messages yet", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ElevatedButton(onPressed: onNewChat, child: const Text("New Message")),
    ]));
  }
}

class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
      Text(error, textAlign: TextAlign.center),
      ElevatedButton(onPressed: onRetry, child: const Text("Retry")),
    ]));
  }
}
