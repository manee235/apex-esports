import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../supabase_config.dart';

class DemoData {
  static const _uuid = Uuid();

  // Active user session state
  static final ValueNotifier<UserProfile?> currentUser =
      ValueNotifier<UserProfile?>(null);
  static final ValueNotifier<Player?> currentPlayerRoster =
      ValueNotifier<Player?>(null);

  /// Global unread chat message counter — drives the navbar badge
  static final ValueNotifier<int> unreadChatCount = ValueNotifier<int>(0);

  // Teams in the club (Now a ValueNotifier for reactivity)
  static final ValueNotifier<List<Team>> teams = ValueNotifier<List<Team>>([
    Team(
      id: 'team-vipers-111',
      name: 'Apex Vipers',
      gameTitle: 'Valorant',
      managerId: 'mgr-marcus-001',
      description:
          'The main Valorant squad representing Apex Esports in Tier 2 Challengers.',
      logoUrl:
          'https://images.unsplash.com/photo-1542751371-adc38448a05e?q=80&w=200&auto=format&fit=crop',
      createdAt: DateTime.now().subtract(const Duration(days: 90)),
      updatedAt: DateTime.now().subtract(const Duration(days: 90)),
    ),
    Team(
      id: 'team-academy-222',
      name: 'Apex Academy',
      gameTitle: 'Mobile Legends',
      managerId: 'mgr-marcus-001',
      description: 'Apex developmental squad training future legends in MLBB.',
      logoUrl:
          'https://images.unsplash.com/photo-1511512578047-dfb367046420?q=80&w=200&auto=format&fit=crop',
      createdAt: DateTime.now().subtract(const Duration(days: 60)),
      updatedAt: DateTime.now().subtract(const Duration(days: 60)),
    ),
  ]);

  // User Profiles list
  static final List<UserProfile> profiles = [
    UserProfile(
      id: 'mgr-marcus-001',
      fullName: 'Marcus Vance',
      email: 'manager@apexesports.com',
      phone: '+94771234567',
      role: 'manager',
      avatarUrl:
          'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?q=80&w=150&auto=format&fit=crop',
      profileCompleted: true,
      createdAt: DateTime.now().subtract(const Duration(days: 100)),
      updatedAt: DateTime.now().subtract(const Duration(days: 100)),
    ),
    UserProfile(
      id: 'plr-leo-002',
      fullName: 'Leo Carter',
      email: 'player@apexesports.com',
      phone: '+94772345678',
      role: 'player',
      avatarUrl:
          'https://images.unsplash.com/photo-1560250097-0b93528c311a?q=80&w=150&auto=format&fit=crop',
      profileCompleted: true,
      createdAt: DateTime.now().subtract(const Duration(days: 80)),
      updatedAt: DateTime.now().subtract(const Duration(days: 80)),
    ),
    UserProfile(
      id: 'plr-sophia-003',
      fullName: 'Sophia Chen',
      email: 'sophia@apexesports.com',
      phone: '+94773456789',
      role: 'player',
      avatarUrl:
          'https://images.unsplash.com/photo-1494790108377-be9c29b29330?q=80&w=150&auto=format&fit=crop',
      profileCompleted: true,
      createdAt: DateTime.now().subtract(const Duration(days: 80)),
      updatedAt: DateTime.now().subtract(const Duration(days: 80)),
    ),
    UserProfile(
      id: 'plr-david-004',
      fullName: 'David Miller',
      email: 'david@apexesports.com',
      phone: '+94774567890',
      role: 'player',
      avatarUrl:
          'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?q=80&w=150&auto=format&fit=crop',
      profileCompleted: true,
      createdAt: DateTime.now().subtract(const Duration(days: 80)),
      updatedAt: DateTime.now().subtract(const Duration(days: 80)),
    ),
    UserProfile(
      id: 'plr-tariq-005',
      fullName: 'Tariq Al-Mansoor',
      email: 'tariq@apexesports.com',
      phone: '+94775678901',
      role: 'player',
      avatarUrl:
          'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?q=80&w=150&auto=format&fit=crop',
      profileCompleted: true,
      createdAt: DateTime.now().subtract(const Duration(days: 70)),
      updatedAt: DateTime.now().subtract(const Duration(days: 70)),
    ),
    UserProfile(
      id: 'plr-elena-006',
      fullName: 'Elena Petrova',
      email: 'elena@apexesports.com',
      phone: '+94776789012',
      role: 'player',
      avatarUrl:
          'https://images.unsplash.com/photo-1544005313-94ddf0286df2?q=80&w=150&auto=format&fit=crop',
      profileCompleted: true,
      createdAt: DateTime.now().subtract(const Duration(days: 70)),
      updatedAt: DateTime.now().subtract(const Duration(days: 70)),
    ),
  ];

  // Roster members (Players table mapping)
  static final ValueNotifier<List<Player>> players =
      ValueNotifier<List<Player>>([
    Player(
      id: 'roster-leo-01',
      profileId: 'plr-leo-002',
      teamId: 'team-vipers-111',
      inGameName: 'Viper-Leo',
      gameRole: 'Duelist',
      jerseyNumber: 7,
      status: 'active',
      joinedAt: DateTime.now().subtract(const Duration(days: 75)),
    ),
    Player(
      id: 'roster-sophia-02',
      profileId: 'plr-sophia-003',
      teamId: 'team-vipers-111',
      inGameName: 'Astra-Sophia',
      gameRole: 'Controller',
      jerseyNumber: 22,
      status: 'active',
      joinedAt: DateTime.now().subtract(const Duration(days: 75)),
    ),
    Player(
      id: 'roster-david-03',
      profileId: 'plr-david-004',
      teamId: 'team-vipers-111',
      inGameName: 'Breach-David',
      gameRole: 'Initiator',
      jerseyNumber: 9,
      status: 'active',
      joinedAt: DateTime.now().subtract(const Duration(days: 75)),
    ),
    Player(
      id: 'roster-tariq-04',
      profileId: 'plr-tariq-005',
      teamId: 'team-vipers-111',
      inGameName: 'Cypher-Tariq',
      gameRole: 'Sentinel',
      jerseyNumber: 15,
      status: 'active',
      joinedAt: DateTime.now().subtract(const Duration(days: 65)),
    ),
    Player(
      id: 'roster-elena-05',
      profileId: 'plr-elena-006',
      teamId: 'team-vipers-111',
      inGameName: 'Sage-Elena',
      gameRole: 'Support / Sentinel',
      jerseyNumber: 3,
      status: 'benched',
      joinedAt: DateTime.now().subtract(const Duration(days: 65)),
    ),
  ]);

  // Matches list
  static final ValueNotifier<List<EsportsMatch>> matches =
      ValueNotifier<List<EsportsMatch>>([
    EsportsMatch(
      id: 'match-completed-01',
      teamId: 'team-vipers-111',
      opponentName: 'Sentinels Gaming',
      matchDate: DateTime.now().subtract(const Duration(days: 3)),
      venue: 'VCT Esports Arena, Stage A',
      status: 'completed',
      result: 'win',
      scoreSummary: '2 - 1 (Split: 13-10, Bind: 11-13, Ascent: 13-9)',
      createdBy: 'mgr-marcus-001',
      createdAt: DateTime.now().subtract(const Duration(days: 5)),
      updatedAt: DateTime.now().subtract(const Duration(days: 3)),
    ),
    EsportsMatch(
      id: 'match-ongoing-02',
      teamId: 'team-vipers-111',
      opponentName: 'Cloud9 Academy',
      matchDate: DateTime.now(), // Live today
      venue: 'Online Regional League',
      status: 'ongoing',
      result: 'pending',
      scoreSummary: '1 - 1 (Sunset: 13-7, Lotus: 8-13, Abyss: Current)',
      createdBy: 'mgr-marcus-001',
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
      updatedAt: DateTime.now(),
    ),
    EsportsMatch(
      id: 'match-scheduled-03',
      teamId: 'team-vipers-111',
      opponentName: 'Fnatic Esports',
      matchDate: DateTime.now().add(const Duration(days: 2, hours: 4)),
      venue: 'Apex LAN Hall, Colombo',
      status: 'scheduled',
      result: 'pending',
      scoreSummary: null,
      createdBy: 'mgr-marcus-001',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    EsportsMatch(
      id: 'match-scheduled-04',
      teamId: 'team-vipers-111',
      opponentName: 'T1 Academy',
      matchDate: DateTime.now().add(const Duration(days: 5, hours: 2)),
      venue: 'Global Stage Online',
      status: 'scheduled',
      result: 'pending',
      scoreSummary: null,
      createdBy: 'mgr-marcus-001',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
  ]);

  // Announcements list
  static final ValueNotifier<List<Announcement>> announcements =
      ValueNotifier<List<Announcement>>([
    Announcement(
      id: 'announce-01',
      teamId: 'team-vipers-111',
      title: 'Main Stage Qualifiers Briefing',
      content:
          'Hello team, the qualifiers schedules are finalized. Strategy briefing is tomorrow at 5 PM on Discord. Attendance is mandatory as we map out map veto preferences.',
      createdBy: 'mgr-marcus-001',
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
    Announcement(
      id: 'announce-02',
      teamId: 'team-vipers-111',
      title: 'Jersey Dispatch Verification',
      content:
          'The custom tournament jerseys are dispatched next week. Please re-check and double verify your jersey size in the Roster page settings before tomorrow morning.',
      createdBy: 'mgr-marcus-001',
      createdAt: DateTime.now().subtract(const Duration(days: 6)),
    ),
  ]);

  // Attendance log database map (matchId -> List<Attendance>)
  static final ValueNotifier<Map<String, List<Attendance>>> attendance =
      ValueNotifier<Map<String, List<Attendance>>>({
    'match-completed-01': [
      Attendance(
          id: 'att-1',
          matchId: 'match-completed-01',
          playerId: 'roster-leo-01',
          status: 'present',
          createdAt: DateTime.now()),
      Attendance(
          id: 'att-2',
          matchId: 'match-completed-01',
          playerId: 'roster-sophia-02',
          status: 'present',
          createdAt: DateTime.now()),
      Attendance(
          id: 'att-3',
          matchId: 'match-completed-01',
          playerId: 'roster-david-03',
          status: 'late',
          notes: 'Device setup delayed',
          createdAt: DateTime.now()),
      Attendance(
          id: 'att-4',
          matchId: 'match-completed-01',
          playerId: 'roster-tariq-04',
          status: 'present',
          createdAt: DateTime.now()),
      Attendance(
          id: 'att-5',
          matchId: 'match-completed-01',
          playerId: 'roster-elena-05',
          status: 'excused',
          notes: 'Back pain treatment',
          createdAt: DateTime.now()),
    ],
  });

  // Notification logs
  static final List<NotificationLog> notifications = [];

  // Re-attach profile details to Player objects
  static List<Player> getPopulatedPlayers(String teamId) {
    return players.value.where((p) => p.teamId == teamId).map((p) {
      final profile = profiles.firstWhere((prof) => prof.id == p.profileId,
          orElse: () => UserProfile(
                id: p.profileId,
                fullName: 'Unknown Player',
                email: 'player@unknown.com',
                phone: '',
                role: 'player',
                profileCompleted: false,
                createdAt: DateTime.now(),
                updatedAt: DateTime.now(),
              ));
      return p.copyWith(profile: profile);
    }).toList();
  }

  // Authentic demo login simulator
  static bool attemptLogin(String email, String password) {
    // Basic test simulator check
    final String cleanEmail = email.trim().toLowerCase();

    if (cleanEmail == 'manager@apexesports.com') {
      final user = profiles.firstWhere((p) => p.id == 'mgr-marcus-001');
      currentUser.value = user;
      currentPlayerRoster.value = null;
      return true;
    }

    if (cleanEmail == 'player@apexesports.com') {
      final user = profiles.firstWhere((p) => p.id == 'plr-leo-002');
      currentUser.value = user;
      currentPlayerRoster.value =
          players.value.firstWhere((p) => p.profileId == user.id);
      return true;
    }

    if (cleanEmail == 'newplayer@apexesports.com') {
      // Find or dynamically seed Kai 'Shadow' Rivers who is a new player
      UserProfile user;
      final existingIndex =
          profiles.indexWhere((p) => p.email == 'newplayer@apexesports.com');
      if (existingIndex >= 0) {
        user = profiles[existingIndex];
      } else {
        user = UserProfile(
          id: 'plr-kai-007',
          fullName: 'Kai Rivers',
          email: 'newplayer@apexesports.com',
          phone: '+94779876543',
          role: 'player',
          avatarUrl:
              'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?q=80&w=150&auto=format&fit=crop',
          profileCompleted: true, // starts with profile set, needs team join
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        profiles.add(user);
      }
      currentUser.value = user;

      // Check if Kai already requested a team
      final rosterSearch = players.value.where((p) => p.profileId == user.id);
      currentPlayerRoster.value =
          rosterSearch.isNotEmpty ? rosterSearch.first : null;
      return true;
    }

    // Dynamic sign-up simulator fallback: create a brand new account
    final user = UserProfile(
      id: _uuid.v4(),
      fullName: 'New Recruit',
      email: cleanEmail,
      phone: '',
      role: 'player',
      avatarUrl: null,
      profileCompleted: false, // forces the profile completed workflow
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    profiles.add(user);
    currentUser.value = user;
    currentPlayerRoster.value = null;
    return true;
  }

  // Profile setup submission
  static void completeProfile({
    required String fullName,
    required String phone,
    String? avatarUrl,
  }) {
    if (currentUser.value == null) return;

    final updated = currentUser.value!.copyWith(
      fullName: fullName,
      phone: phone,
      avatarUrl: avatarUrl ??
          'https://images.unsplash.com/photo-1566492031773-4f4e44671857?q=80&w=150&auto=format&fit=crop',
      profileCompleted: true,
      updatedAt: DateTime.now(),
    );

    // Update in list
    final index = profiles.indexWhere((p) => p.id == updated.id);
    if (index >= 0) {
      profiles[index] = updated;
    } else {
      profiles.add(updated);
    }

    currentUser.value = updated;
  }

  // Submit Join Request
  static void submitJoinRequest({
    required String teamId,
    required String inGameName,
    required String gameRole,
    required int jerseyNumber,
  }) {
    if (currentUser.value == null) return;

    final request = Player(
      id: 'req-${_uuid.v4()}',
      profileId: currentUser.value!.id,
      teamId: teamId,
      inGameName: inGameName,
      gameRole: gameRole,
      jerseyNumber: jerseyNumber,
      status: 'pending',
      joinedAt: DateTime.now(),
    );

    // Append to in-memory players
    final list = List<Player>.from(players.value)..add(request);
    players.value = list;
    currentPlayerRoster.value = request;
  }

  // Manager Approve Request
  static void approveJoinRequest(String playerId) {
    final list = players.value.map((p) {
      if (p.id == playerId) {
        final approved = p.copyWith(status: 'active');
        // Update current player if it's the logged-in user
        if (currentUser.value != null && p.profileId == currentUser.value!.id) {
          currentPlayerRoster.value = approved;
        }
        return approved;
      }
      return p;
    }).toList();

    players.value = list;

    // Log in notifications
    final approvedPlayer = players.value.firstWhere((p) => p.id == playerId);
    notifications.add(NotificationLog(
      id: _uuid.v4(),
      senderId: currentUser.value?.id ?? 'sys',
      recipientId: approvedPlayer.profileId,
      teamId: approvedPlayer.teamId,
      message: 'Your join request for team has been approved!',
      type: 'in_app',
      status: 'sent',
      sentAt: DateTime.now(),
      createdAt: DateTime.now(),
    ));
  }

  // Manager Reject Request
  static void rejectJoinRequest(String playerId) {
    final approvedPlayer = players.value.firstWhere((p) => p.id == playerId);

    final list = List<Player>.from(players.value)
      ..removeWhere((p) => p.id == playerId);
    players.value = list;

    if (currentUser.value != null &&
        approvedPlayer.profileId == currentUser.value!.id) {
      currentPlayerRoster.value = null;
    }

    notifications.add(NotificationLog(
      id: _uuid.v4(),
      senderId: currentUser.value?.id ?? 'sys',
      recipientId: approvedPlayer.profileId,
      teamId: approvedPlayer.teamId,
      message: 'Your join request was rejected. Please contact the manager.',
      type: 'in_app',
      status: 'sent',
      sentAt: DateTime.now(),
      createdAt: DateTime.now(),
    ));
  }

  // Create Match
  static void createMatch({
    required String opponentName,
    required DateTime matchDate,
    required String venue,
    required String teamId,
  }) {
    final match = EsportsMatch(
      id: 'match-${_uuid.v4()}',
      teamId: teamId,
      opponentName: opponentName,
      matchDate: matchDate,
      venue: venue,
      status: 'scheduled',
      result: 'pending',
      scoreSummary: null,
      createdBy: currentUser.value?.id ?? 'mgr-marcus-001',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    matches.value = List<EsportsMatch>.from(matches.value)..insert(0, match);
  }

  // Create Team
  static void createTeam({
    required String name,
    required String gameTitle,
    String? description,
    String? logoUrl,
  }) {
    final team = Team(
      id: 'team-${_uuid.v4()}',
      name: name,
      gameTitle: gameTitle,
      managerId: currentUser.value?.id ?? 'mgr-marcus-001',
      description: description,
      logoUrl: logoUrl ??
          'https://images.unsplash.com/photo-1542751371-adc38448a05e?q=80&w=200&auto=format&fit=crop',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    teams.value = List<Team>.from(teams.value)..add(team);
  }

  // Update Match Score / Status
  static void updateMatch({
    required String matchId,
    required String status,
    required String result,
    required String? scoreSummary,
  }) {
    matches.value = matches.value.map((m) {
      if (m.id == matchId) {
        return m.copyWith(
          status: status,
          result: result,
          scoreSummary: scoreSummary,
          updatedAt: DateTime.now(),
        );
      }
      return m;
    }).toList();
  }

  // Create Announcement
  static void createAnnouncement({
    required String title,
    required String content,
    required String teamId,
  }) {
    final ann = Announcement(
      id: 'ann-${_uuid.v4()}',
      teamId: teamId,
      title: title,
      content: content,
      createdBy: currentUser.value?.id ?? 'mgr-marcus-001',
      createdAt: DateTime.now(),
    );

    announcements.value = List<Announcement>.from(announcements.value)
      ..insert(0, ann);

    // Create notifications for all players in this team
    final teamPlayers =
        players.value.where((p) => p.teamId == teamId && p.status == 'active');
    for (final p in teamPlayers) {
      final prof = profiles.firstWhere((u) => u.id == p.profileId,
          orElse: () => UserProfile(
              id: '',
              fullName: '',
              email: '',
              phone: '',
              role: '',
              profileCompleted: false,
              createdAt: DateTime.now(),
              updatedAt: DateTime.now()));
      notifications.add(NotificationLog(
        id: _uuid.v4(),
        senderId: currentUser.value?.id ?? 'mgr-marcus-001',
        recipientId: p.profileId,
        teamId: teamId,
        announcementId: ann.id,
        message: 'ANNOUNCEMENT: $title\n$content',
        phoneNumber: prof.phone,
        type: 'both',
        status: 'sent',
        sentAt: DateTime.now(),
        createdAt: DateTime.now(),
      ));
    }
  }

  // Update Announcement
  static void updateAnnouncement({
    required String id,
    required String title,
    required String content,
  }) {
    announcements.value = announcements.value.map((a) {
      if (a.id == id) {
        return Announcement(
          id: a.id,
          teamId: a.teamId,
          title: title,
          content: content,
          createdBy: a.createdBy,
          createdAt: a.createdAt,
        );
      }
      return a;
    }).toList();
  }

  // Delete Announcement
  static void deleteAnnouncement(String id) {
    announcements.value = List<Announcement>.from(announcements.value)
      ..removeWhere((a) => a.id == id);
  }

  // Mark Roster Attendance
  static void markRosterAttendance({
    required String matchId,
    required String playerId,
    required String status,
    String? notes,
  }) {
    final currentMap = Map<String, List<Attendance>>.from(attendance.value);
    final matchAttendance = currentMap[matchId] != null
        ? List<Attendance>.from(currentMap[matchId]!)
        : <Attendance>[];

    final existingIndex =
        matchAttendance.indexWhere((a) => a.playerId == playerId);

    if (existingIndex >= 0) {
      matchAttendance[existingIndex] = Attendance(
        id: matchAttendance[existingIndex].id,
        matchId: matchId,
        playerId: playerId,
        status: status,
        notes: notes,
        markedBy: currentUser.value?.id,
        createdAt: DateTime.now(),
      );
    } else {
      matchAttendance.add(Attendance(
        id: 'att-${_uuid.v4()}',
        matchId: matchId,
        playerId: playerId,
        status: status,
        notes: notes,
        markedBy: currentUser.value?.id,
        createdAt: DateTime.now(),
      ));
    }

    currentMap[matchId] = matchAttendance;
    attendance.value = currentMap;
  }

  static void logout() {
    currentUser.value = null;
    currentPlayerRoster.value = null;
  }

  // Clear mock data lists when starting live mode to avoid polluting the UI
  static void clearMockData() {
    teams.value = [];
    profiles.clear();
    players.value = [];
    matches.value = [];
    announcements.value = [];
    attendance.value = {};
  }

  static void loadSampleData() {
    // This can be implemented to re-seed the ValueNotifiers with default 
    // mock data if needed after clearMockData() is called.
    debugPrint("Apex Esports: loadSampleData called.");
  }

  // Fetch live tables from Supabase into DemoData notifiers
  static Future<void> syncFromSupabase() async {
    if (SupabaseConfig.useDemoMode.value) return;

    try {
      final client = SupabaseConfig.client;

      // 1. Fetch teams
      final teamsRes = await client.from('teams').select();
      final fetchedTeams = (teamsRes as List)
          .map((row) => Team.fromJson(row as Map<String, dynamic>))
          .toList();

      if (fetchedTeams.isEmpty) {
        // Live DB has no data yet — load premium sample data fallback
        loadSampleData();
        debugPrint(
            "Apex Esports: Live database is empty. Loaded sample data fallbacks.");
        return;
      }

      teams.value = fetchedTeams;

      // 2. Fetch profiles
      final profilesRes = await client.from('profiles').select();
      final fetchedProfiles = (profilesRes as List)
          .map((row) => UserProfile.fromJson(row as Map<String, dynamic>))
          .toList();
      profiles.clear();
      profiles.addAll(fetchedProfiles);

      // 3. Fetch players
      final playersRes = await client.from('players').select();
      final fetchedPlayers = (playersRes as List)
          .map((row) => Player.fromJson(row as Map<String, dynamic>))
          .toList();
      players.value = fetchedPlayers;

      // 4. Fetch matches
      final matchesRes = await client.from('matches').select();
      final fetchedMatches = (matchesRes as List)
          .map((row) => EsportsMatch.fromJson(row as Map<String, dynamic>))
          .toList();
      matches.value = fetchedMatches;

      // 5. Fetch announcements
      final annRes = await client.from('announcements').select();
      final fetchedAnn = (annRes as List)
          .map((row) => Announcement.fromJson(row as Map<String, dynamic>))
          .toList();
      announcements.value = fetchedAnn;

      // 6. Fetch attendance
      final attRes = await client.from('attendance').select();
      final fetchedAtt = (attRes as List)
          .map((row) => Attendance.fromJson(row as Map<String, dynamic>))
          .toList();

      final Map<String, List<Attendance>> attMap = {};
      for (final att in fetchedAtt) {
        if (!attMap.containsKey(att.matchId)) {
          attMap[att.matchId] = [];
        }
        attMap[att.matchId]!.add(att);
      }
      attendance.value = attMap;

      debugPrint(
          "Apex Esports: Synced successfully from Supabase live database.");
    } catch (e) {
      debugPrint("Error syncing from Supabase: $e");
    }
  }

  static Future<void> updateProfileAndRoster({
    required String fullName,
    required String phone,
    String? inGameName,
    String? gameRole,
    int? jerseyNumber,
  }) async {
    if (SupabaseConfig.useDemoMode.value) {
      final user =
          currentUser.value?.copyWith(fullName: fullName, phone: phone);
      currentUser.value = user;
      if (currentPlayerRoster.value != null) {
        currentPlayerRoster.value = currentPlayerRoster.value?.copyWith(
          inGameName: inGameName,
          gameRole: gameRole,
          jerseyNumber: jerseyNumber,
        );
      }
      return;
    }

    final client = SupabaseConfig.client;
    final userId = client.auth.currentUser!.id;

    await client.from('profiles').update({
      'full_name': fullName,
      'phone': phone,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', userId);

    if (currentPlayerRoster.value != null) {
      await client.from('players').update({
        'in_game_name': inGameName,
        'game_role': gameRole,
        'jersey_number': jerseyNumber,
      }).eq('profile_id', userId);
    }

    await syncFromSupabase();

    final res = await client.from('profiles').select().eq('id', userId).single();
    currentUser.value = UserProfile.fromJson(res);

    if (currentUser.value?.role == 'player') {
      final rosterRes = await client
          .from('players')
          .select()
          .eq('profile_id', userId)
          .maybeSingle();
      if (rosterRes != null) {
        currentPlayerRoster.value = Player.fromJson(
            rosterRes as Map<String, dynamic>,
            userProfile: currentUser.value);
      }
    }
  }
}
