import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../core/theme.dart';
import '../core/demo_data.dart';
import '../models/models.dart';
import '../supabase_config.dart';
import '../core/notification_service.dart';

class ChatRoomScreen extends StatefulWidget {
  final String conversationId;
  final String otherUserName;
  final String? otherUserAvatarUrl;

  const ChatRoomScreen({
    super.key,
    required this.conversationId,
    required this.otherUserName,
    this.otherUserAvatarUrl,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final _uuid = const Uuid();

  List<ChatMessage> _messages = [];
  bool _isLoading = true;
  bool _isSending = false;
  StreamSubscription<dynamic>? _subscription;

  OverlayEntry? _notifOverlay;

  @override
  void initState() {
    super.initState();
    DemoData.unreadChatCount.value = 0;
    _loadMessages();
    if (!SupabaseConfig.useDemoMode.value) {
      _subscribeRealtime();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _msgController.dispose();
    _scrollController.dispose();
    _notifOverlay?.remove();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      if (SupabaseConfig.useDemoMode.value) {
        _messages = _buildDemoMessages();
      } else {
        final client = SupabaseConfig.client;
        final rows = await client
            .from('messages')
            .select('*, profiles!sender_id(full_name, avatar_url)')
            .eq('conversation_id', widget.conversationId)
            .eq('is_deleted', false)
            .order('created_at', ascending: true);

        _messages = (rows as List).map((row) {
          final profile = row['profiles'] as Map<String, dynamic>?;
          return ChatMessage.fromJson(
            row as Map<String, dynamic>,
            senderName: profile?['full_name'] as String? ?? 'Unknown',
            senderAvatarUrl: profile?['avatar_url'] as String?,
          );
        }).toList();
      }
    } catch (e) {
      debugPrint('Chat load error: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
        _scrollToBottom();
      }
    }
  }

  void _subscribeRealtime() {
    final client = SupabaseConfig.client;
    _subscription = client
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', widget.conversationId)
        .order('created_at', ascending: true)
        .listen((rows) {
      if (!mounted) return;
      
      final me = DemoData.currentUser.value!;
      final incoming = rows.where((r) => r['is_deleted'] == false).map((row) => ChatMessage.fromJson(
            row as Map<String, dynamic>,
            senderName: row['sender_id'] == me.id ? me.fullName : widget.otherUserName,
            senderAvatarUrl: row['sender_id'] == me.id ? me.avatarUrl : widget.otherUserAvatarUrl,
          )).toList();

      final prevCount = _messages.length;
      setState(() => _messages = incoming);

      if (incoming.length > prevCount) {
        final newest = incoming.last;
        if (newest.senderId != me.id) {
          _showInAppNotification(newest);
          NotificationService.showNotification(
            id: newest.id.hashCode,
            title: newest.senderName.isNotEmpty ? newest.senderName : widget.otherUserName,
            body: newest.content,
          );
        }
        _scrollToBottom();
      }
    });
  }

  void _showInAppNotification(ChatMessage msg) {
    _notifOverlay?.remove();
    _notifOverlay = OverlayEntry(
      builder: (_) => _NotificationBanner(
        senderName: msg.senderName.isNotEmpty ? msg.senderName : widget.otherUserName,
        message: msg.content,
        avatarUrl: msg.senderAvatarUrl ?? widget.otherUserAvatarUrl,
        onDismiss: () {
          _notifOverlay?.remove();
          _notifOverlay = null;
        },
      ),
    );
    Overlay.of(context).insert(_notifOverlay!);
    Future.delayed(const Duration(seconds: 3), () {
      if (_notifOverlay != null) {
        _notifOverlay?.remove();
        _notifOverlay = null;
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _msgController.text.trim();
    if (text.isEmpty) return;
    final me = DemoData.currentUser.value!;

    _msgController.clear();
    setState(() => _isSending = true);

    if (SupabaseConfig.useDemoMode.value) {
      final newMsg = ChatMessage(
        id: _uuid.v4(),
        conversationId: widget.conversationId,
        senderId: me.id,
        senderName: me.fullName,
        senderAvatarUrl: me.avatarUrl,
        content: text,
        createdAt: DateTime.now(),
      );
      setState(() {
        _messages.add(newMsg);
        _isSending = false;
      });
      _scrollToBottom();
    } else {
      try {
        await SupabaseConfig.client.from('messages').insert({
          'conversation_id': widget.conversationId,
          'sender_id': me.id,
          'content': text,
          'type': 'text',
        });
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to send: $e')),
          );
          _msgController.text = text;
        }
      } finally {
        if (mounted) setState(() => _isSending = false);
      }
    }
  }

  Future<void> _deleteMessage(ChatMessage msg) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1D2E),
        title: const Text('Delete Message?', style: TextStyle(color: Colors.white)),
        content: const Text('This will remove the message for everyone.', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );

    if (confirm != true) return;

    if (SupabaseConfig.useDemoMode.value) {
      setState(() => _messages.removeWhere((m) => m.id == msg.id));
    } else {
      try {
        await SupabaseConfig.client.from('messages').update({'is_deleted': true}).eq('id', msg.id);
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _deleteConversation() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1D2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Delete Chat?', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: Colors.white)),
        content: Text('All messages in this chat will be permanently hidden.', style: GoogleFonts.poppins(fontSize: 13, color: Colors.white60)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.white54))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('Delete', style: GoogleFonts.poppins(color: Colors.redAccent, fontWeight: FontWeight.w700))),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    if (SupabaseConfig.useDemoMode.value) {
      setState(() => _messages.clear());
      Navigator.of(context).pop();
    } else {
      try {
        await SupabaseConfig.client.from('messages').update({'is_deleted': true}).eq('conversation_id', widget.conversationId);
        if (mounted) Navigator.of(context).pop();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to delete: $e')));
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  List<ChatMessage> _buildDemoMessages() {
    final me = DemoData.currentUser.value!;
    final otherId = 'other-${widget.conversationId}';
    final now = DateTime.now();
    return [
      ChatMessage(
        id: '1', conversationId: widget.conversationId,
        senderId: otherId, senderName: widget.otherUserName,
        senderAvatarUrl: widget.otherUserAvatarUrl,
        content: "Hey! Ready for the match tomorrow? 🎮",
        createdAt: now.subtract(const Duration(minutes: 32)),
      ),
      ChatMessage(
        id: '2', conversationId: widget.conversationId,
        senderId: me.id, senderName: me.fullName,
        senderAvatarUrl: me.avatarUrl,
        content: "Yeah, definitely! Grinding ranked all day 💪",
        createdAt: now.subtract(const Duration(minutes: 30)),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final me = DemoData.currentUser.value!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppTheme.darkBg : AppTheme.lightBg;
    final primaryAccent = isDark ? AppTheme.darkAccentCyan : AppTheme.lightAccentBlue;
    final surfaceColor = isDark ? const Color(0xFF181D35) : const Color(0xFFF1F4FF);
    final headerColor = isDark ? const Color(0xFF141826) : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: headerColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: isDark ? Colors.white : AppTheme.lightTextPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundImage: widget.otherUserAvatarUrl != null ? NetworkImage(widget.otherUserAvatarUrl!) : null,
              child: widget.otherUserAvatarUrl == null ? Text(widget.otherUserName[0].toUpperCase()) : null,
            ),
            const SizedBox(width: 10),
            Text(widget.otherUserName, style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700, color: isDark ? Colors.white : AppTheme.lightTextPrimary)),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (val) { if (val == 'delete') _deleteConversation(); },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'delete', child: Text('Delete Entire Chat', style: TextStyle(color: Colors.redAccent))),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              itemCount: _messages.length,
              itemBuilder: (context, i) {
                final msg = _messages[i];
                final isMe = msg.senderId == me.id;
                return GestureDetector(
                  onLongPress: isMe ? () => _deleteMessage(msg) : null,
                  child: _MessageBubble(
                    message: msg,
                    isMe: isMe,
                    showAvatar: !isMe,
                    showTime: true,
                    isDark: isDark,
                    primaryAccent: primaryAccent,
                    surfaceColor: surfaceColor,
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            color: headerColor,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _msgController,
                    decoration: const InputDecoration(hintText: 'Type a message...', border: InputBorder.none),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                IconButton(icon: Icon(Icons.send, color: primaryAccent), onPressed: _sendMessage),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  final DateTime date;
  final bool isDark;
  const _DateChip({required this.date, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final label = DateFormat('MMM d, yyyy').format(date);
    return Center(child: Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)));
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isMe;
  final bool showAvatar;
  final bool showTime;
  final bool isDark;
  final Color primaryAccent;
  final Color surfaceColor;

  const _MessageBubble({
    required this.message,
    required this.isMe,
    required this.showAvatar,
    required this.showTime,
    required this.isDark,
    required this.primaryAccent,
    required this.surfaceColor,
  });

  @override
  Widget build(BuildContext context) {
    final bubbleBg = isMe ? primaryAccent : surfaceColor;
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: bubbleBg, borderRadius: BorderRadius.circular(12)),
        child: Text(message.content, style: TextStyle(color: isMe ? Colors.white : (isDark ? Colors.white : Colors.black87))),
      ),
    );
  }
}

class _NotificationBanner extends StatefulWidget {
  final String senderName;
  final String message;
  final String? avatarUrl;
  final VoidCallback onDismiss;

  const _NotificationBanner({
    required this.senderName,
    required this.message,
    required this.onDismiss,
    this.avatarUrl,
  });

  @override
  State<_NotificationBanner> createState() => _NotificationBannerState();
}

class _NotificationBannerState extends State<_NotificationBanner> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
    _slide = Tween<Offset>(begin: const Offset(0, -1), end: Offset.zero).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _ctrl.forward();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 50, left: 16, right: 16,
      child: SlideTransition(
        position: _slide,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFF1E2340), borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                CircleAvatar(radius: 15, child: Text(widget.senderName[0])),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.senderName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  Text(widget.message, style: const TextStyle(color: Colors.white70), maxLines: 1),
                ])),
                IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: widget.onDismiss),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
