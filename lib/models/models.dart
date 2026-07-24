class UserProfile {
  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String role; // 'player', 'manager'
  final String? avatarUrl;
  final bool profileCompleted;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.role,
    this.avatarUrl,
    required this.profileCompleted,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      fullName: json['full_name'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String,
      role: json['role'] as String,
      avatarUrl: json['avatar_url'] as String?,
      profileCompleted: json['profile_completed'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'email': email,
      'phone': phone,
      'role': role,
      'avatar_url': avatarUrl,
      'profile_completed': profileCompleted,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  UserProfile copyWith({
    String? fullName,
    String? phone,
    String? role,
    String? avatarUrl,
    bool? profileCompleted,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      profileCompleted: profileCompleted ?? this.profileCompleted,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class Team {
  final String id;
  final String name;
  final String gameTitle;
  final String managerId;
  final String? description;
  final String? logoUrl;
  final DateTime createdAt;
  final DateTime updatedAt;

  Team({
    required this.id,
    required this.name,
    required this.gameTitle,
    required this.managerId,
    this.description,
    this.logoUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Team.fromJson(Map<String, dynamic> json) {
    return Team(
      id: json['id'] as String,
      name: json['name'] as String,
      gameTitle: json['game_title'] as String,
      managerId: json['manager_id'] as String,
      description: json['description'] as String?,
      logoUrl: json['logo_url'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'game_title': gameTitle,
      'manager_id': managerId,
      'description': description,
      'logo_url': logoUrl,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

class Player {
  final String id;
  final String profileId;
  final String teamId;
  final String inGameName;
  final String? gameRole;
  final int? jerseyNumber;
  final String status; // 'pending', 'active', 'benched', 'removed'
  final DateTime joinedAt;
  final UserProfile? profile; // Nested profile information

  Player({
    required this.id,
    required this.profileId,
    required this.teamId,
    required this.inGameName,
    this.gameRole,
    this.jerseyNumber,
    required this.status,
    required this.joinedAt,
    this.profile,
  });

  factory Player.fromJson(Map<String, dynamic> json, {UserProfile? userProfile}) {
    return Player(
      id: json['id'] as String,
      profileId: json['profile_id'] as String,
      teamId: json['team_id'] as String,
      inGameName: json['in_game_name'] as String,
      gameRole: json['game_role'] as String?,
      jerseyNumber: json['jersey_number'] as int?,
      status: json['status'] as String,
      joinedAt: DateTime.parse(json['joined_at'] as String),
      profile: userProfile ?? (json['profile'] != null ? UserProfile.fromJson(json['profile'] as Map<String, dynamic>) : null),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'profile_id': profileId,
      'team_id': teamId,
      'in_game_name': inGameName,
      'game_role': gameRole,
      'jersey_number': jerseyNumber,
      'status': status,
      'joined_at': joinedAt.toIso8601String(),
    };
  }

  Player copyWith({
    String? status,
    String? gameRole,
    int? jerseyNumber,
    String? inGameName,
    UserProfile? profile,
  }) {
    return Player(
      id: id,
      profileId: profileId,
      teamId: teamId,
      inGameName: inGameName ?? this.inGameName,
      gameRole: gameRole ?? this.gameRole,
      jerseyNumber: jerseyNumber ?? this.jerseyNumber,
      status: status ?? this.status,
      joinedAt: joinedAt,
      profile: profile ?? this.profile,
    );
  }
}

class EsportsMatch {
  final String id;
  final String teamId;
  final String opponentName;
  final DateTime matchDate;
  final String? venue;
  final String status; // 'scheduled', 'ongoing', 'completed', 'cancelled'
  final String result; // 'win', 'loss', 'draw', 'pending'
  final String? scoreSummary;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  EsportsMatch({
    required this.id,
    required this.teamId,
    required this.opponentName,
    required this.matchDate,
    this.venue,
    required this.status,
    required this.result,
    this.scoreSummary,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  factory EsportsMatch.fromJson(Map<String, dynamic> json) {
    return EsportsMatch(
      id: json['id'] as String,
      teamId: json['team_id'] as String,
      opponentName: json['opponent_name'] as String,
      matchDate: DateTime.parse(json['match_date'] as String),
      venue: json['venue'] as String?,
      status: json['status'] as String,
      result: json['result'] as String,
      scoreSummary: json['score_summary'] as String?,
      createdBy: json['created_by'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'team_id': teamId,
      'opponent_name': opponentName,
      'match_date': matchDate.toIso8601String(),
      'venue': venue,
      'status': status,
      'result': result,
      'score_summary': scoreSummary,
      'created_by': createdBy,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  EsportsMatch copyWith({
    String? opponentName,
    DateTime? matchDate,
    String? venue,
    String? status,
    String? result,
    String? scoreSummary,
    DateTime? updatedAt,
  }) {
    return EsportsMatch(
      id: id,
      teamId: teamId,
      opponentName: opponentName ?? this.opponentName,
      matchDate: matchDate ?? this.matchDate,
      venue: venue ?? this.venue,
      status: status ?? this.status,
      result: result ?? this.result,
      scoreSummary: scoreSummary ?? this.scoreSummary,
      createdBy: createdBy,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class Attendance {
  final String id;
  final String matchId;
  final String playerId;
  final String status; // 'present', 'absent', 'late', 'excused'
  final String? notes;
  final String? markedBy;
  final DateTime createdAt;

  Attendance({
    required this.id,
    required this.matchId,
    required this.playerId,
    required this.status,
    this.notes,
    this.markedBy,
    required this.createdAt,
  });

  factory Attendance.fromJson(Map<String, dynamic> json) {
    return Attendance(
      id: json['id'] as String,
      matchId: json['match_id'] as String,
      playerId: json['player_id'] as String,
      status: json['status'] as String,
      notes: json['notes'] as String?,
      markedBy: json['marked_by'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'match_id': matchId,
      'player_id': playerId,
      'status': status,
      'notes': notes,
      'marked_by': markedBy,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class Announcement {
  final String id;
  final String teamId;
  final String title;
  final String content;
  final String createdBy;
  final DateTime createdAt;

  Announcement({
    required this.id,
    required this.teamId,
    required this.title,
    required this.content,
    required this.createdBy,
    required this.createdAt,
  });

  factory Announcement.fromJson(Map<String, dynamic> json) {
    return Announcement(
      id: json['id'] as String,
      teamId: json['team_id'] as String,
      title: json['title'] as String,
      content: json['content'] as String,
      createdBy: json['created_by'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'team_id': teamId,
      'title': title,
      'content': content,
      'created_by': createdBy,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class NotificationLog {
  final String id;
  final String senderId;
  final String? recipientId;
  final String? teamId;
  final String? announcementId;
  final String? matchId;
  final String message;
  final String? phoneNumber;
  final String type; // 'sms', 'in_app', 'both'
  final String status; // 'pending', 'sent', 'failed'
  final String? providerRef;
  final DateTime? sentAt;
  final DateTime createdAt;

  NotificationLog({
    required this.id,
    required this.senderId,
    this.recipientId,
    this.teamId,
    this.announcementId,
    this.matchId,
    required this.message,
    this.phoneNumber,
    required this.type,
    required this.status,
    this.providerRef,
    this.sentAt,
    required this.createdAt,
  });

  factory NotificationLog.fromJson(Map<String, dynamic> json) {
    return NotificationLog(
      id: json['id'] as String,
      senderId: json['sender_id'] as String,
      recipientId: json['recipient_id'] as String?,
      teamId: json['team_id'] as String?,
      announcementId: json['announcement_id'] as String?,
      matchId: json['match_id'] as String?,
      message: json['message'] as String,
      phoneNumber: json['phone_number'] as String?,
      type: json['type'] as String,
      status: json['status'] as String,
      providerRef: json['provider_ref'] as String?,
      sentAt: json['sent_at'] != null ? DateTime.parse(json['sent_at'] as String) : null,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sender_id': senderId,
      'recipient_id': recipientId,
      'team_id': teamId,
      'announcement_id': announcementId,
      'match_id': matchId,
      'message': message,
      'phone_number': phoneNumber,
      'type': type,
      'status': status,
      'provider_ref': providerRef,
      'sent_at': sentAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CHAT MODELS
// ─────────────────────────────────────────────────────────────────────────────

class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String senderName;
  final String? senderAvatarUrl;
  final String content;
  final String type; // 'text' | 'image'
  final String? imageUrl;
  final bool isDeleted;
  final DateTime createdAt;

  ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    this.senderAvatarUrl,
    required this.content,
    this.type = 'text',
    this.imageUrl,
    this.isDeleted = false,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json,
      {String senderName = '', String? senderAvatarUrl}) {
    return ChatMessage(
      id: json['id'] as String,
      conversationId: json['conversation_id'] as String,
      senderId: json['sender_id'] as String,
      senderName: senderName,
      senderAvatarUrl: senderAvatarUrl,
      content: json['content'] as String,
      type: json['type'] as String? ?? 'text',
      imageUrl: json['image_url'] as String?,
      isDeleted: json['is_deleted'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toInsertJson() => {
        'conversation_id': conversationId,
        'sender_id': senderId,
        'content': content,
        'type': type,
        if (imageUrl != null) 'image_url': imageUrl,
      };
}

class ChatConversation {
  final String id;
  final String type; // 'direct' | 'group'
  final String? name;
  final String? avatarUrl;
  final String? lastMessage;
  final String? lastSenderName;
  final DateTime? lastMessageAt;
  final DateTime updatedAt;

  // Populated after fetching — the other participant (for direct chats)
  final String? otherUserId;
  final String? otherUserName;
  final String? otherUserAvatarUrl;

  ChatConversation({
    required this.id,
    required this.type,
    this.name,
    this.avatarUrl,
    this.lastMessage,
    this.lastSenderName,
    this.lastMessageAt,
    required this.updatedAt,
    this.otherUserId,
    this.otherUserName,
    this.otherUserAvatarUrl,
  });

  /// Display name for the conversation in the chat list
  String displayName(String currentUserId) {
    if (type == 'group') return name ?? 'Group Chat';
    return otherUserName ?? 'Unknown';
  }

  /// Avatar URL to display in the chat list
  String? displayAvatar() {
    if (type == 'group') return avatarUrl;
    return otherUserAvatarUrl;
  }

  factory ChatConversation.fromJson(Map<String, dynamic> json) {
    return ChatConversation(
      id: json['conversation_id'] as String? ?? json['id'] as String,
      type: json['type'] as String? ?? 'direct',
      name: json['name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      lastMessage: json['last_message'] as String?,
      lastSenderName: json['last_sender_name'] as String?,
      lastMessageAt: json['last_message_at'] != null
          ? DateTime.parse(json['last_message_at'] as String)
          : null,
      updatedAt: DateTime.parse(
          json['updated_at'] as String? ?? DateTime.now().toIso8601String()),
    );
  }
}

