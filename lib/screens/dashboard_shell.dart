import 'dart:async';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/demo_data.dart';
import '../core/notification_service.dart';
import '../supabase_config.dart';
import '../models/models.dart';
import 'home_screen.dart';
import 'matches_screen.dart';
import 'roster_screen.dart';
import 'attendance_screen.dart';
import 'manager_control_screen.dart';
import 'chat_list_screen.dart';

class DashboardShell extends StatefulWidget {
  const DashboardShell({super.key});

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  int _currentIndex = 0;
  
  // Real-time notification listening state
  StreamSubscription? _announcementSubscription;
  StreamSubscription? _matchSubscription;
  StreamSubscription? _playerSubscription;
  
  final Set<String> _knownAnnouncementIds = {};
  final Set<String> _knownMatchIds = {};
  bool _isFirstAnnouncementLoad = true;
  bool _isFirstMatchLoad = true;

  @override
  void initState() {
    super.initState();
    _requestNotificationPermission();
    _setupRealtimeListeners();
    
    // Listen for roster changes or team loading to re-setup listeners
    DemoData.currentPlayerRoster.addListener(_setupRealtimeListeners);
    DemoData.teams.addListener(_setupRealtimeListeners);
  }

  @override
  void dispose() {
    DemoData.currentPlayerRoster.removeListener(_setupRealtimeListeners);
    DemoData.teams.removeListener(_setupRealtimeListeners);
    _announcementSubscription?.cancel();
    _matchSubscription?.cancel();
    _playerSubscription?.cancel();
    super.dispose();
  }

  void _setupRealtimeListeners() {
    if (SupabaseConfig.useDemoMode.value) return;

    final user = DemoData.currentUser.value;
    if (user == null) return;

    String? teamId;
    if (user.role == 'player') {
      teamId = DemoData.currentPlayerRoster.value?.teamId;
    } else if (user.role == 'manager') {
      if (DemoData.teams.value.isNotEmpty) {
        teamId = DemoData.teams.value.first.id;
      }
    }

    if (teamId != null) {
      debugPrint("Apex Esports: Setting up Realtime listeners for Team: $teamId");
      _subscribeToAnnouncements(teamId);
      _subscribeToMatches(teamId);
      _subscribeToPlayers(teamId);
    }
  }

  void _subscribeToAnnouncements(String teamId) {
    _announcementSubscription?.cancel();
    _isFirstAnnouncementLoad = true;

    _announcementSubscription = SupabaseConfig.client
        .from('announcements')
        .stream(primaryKey: ['id'])
        .eq('team_id', teamId)
        .order('created_at', ascending: false)
        .listen((data) {
          debugPrint("Apex Esports: Announcement stream update received (${data.length} items)");
          final List<Announcement> announcements = data.map((row) => Announcement.fromJson(row)).toList();
          
          // Update global state for UI reactivity (HomeScreen etc.)
          DemoData.announcements.value = announcements;

          if (_isFirstAnnouncementLoad) {
            for (final ann in announcements) {
              _knownAnnouncementIds.add(ann.id);
            }
            _isFirstAnnouncementLoad = false;
            return;
          }

          for (final ann in announcements) {
            if (!_knownAnnouncementIds.contains(ann.id)) {
              _knownAnnouncementIds.add(ann.id);
              
              // Only notify if not self
              if (ann.createdBy != DemoData.currentUser.value?.id) {
                NotificationService.showNotification(
                  id: ann.id.hashCode,
                  title: "CLUB BROADCAST: ${ann.title}",
                  body: ann.content,
                );
              }
            }
          }
        }, onError: (e) => debugPrint("Apex Esports: Announcement stream error: $e"));
  }

  void _subscribeToMatches(String teamId) {
    _matchSubscription?.cancel();
    _isFirstMatchLoad = true;

    _matchSubscription = SupabaseConfig.client
        .from('matches')
        .stream(primaryKey: ['id'])
        .eq('team_id', teamId)
        .order('match_date', ascending: true)
        .listen((data) {
          debugPrint("Apex Esports: Match stream update received (${data.length} items)");
          final List<EsportsMatch> matches = data.map((row) => EsportsMatch.fromJson(row)).toList();
          DemoData.matches.value = matches;

          if (_isFirstMatchLoad) {
            for (final m in matches) {
              _knownMatchIds.add(m.id);
            }
            _isFirstMatchLoad = false;
            return;
          }

          for (final m in matches) {
            if (!_knownMatchIds.contains(m.id)) {
              _knownMatchIds.add(m.id);
              
              if (m.createdBy != DemoData.currentUser.value?.id) {
                NotificationService.showNotification(
                  id: m.id.hashCode,
                  title: "NEW MATCH SCHEDULED",
                  body: "Vs ${m.opponentName} at ${m.venue ?? 'TBD'}",
                );
              }
            }
          }
        }, onError: (e) => debugPrint("Apex Esports: Match stream error: $e"));
  }

  void _subscribeToPlayers(String teamId) {
    _playerSubscription?.cancel();
    _playerSubscription = SupabaseConfig.client
        .from('players')
        .stream(primaryKey: ['id'])
        .eq('team_id', teamId)
        .listen((data) {
          debugPrint("Apex Esports: Player stream update received (${data.length} items)");
          final List<Player> players = data.map((row) => Player.fromJson(row)).toList();
          
          // Update global players list to refresh roster screen instantly
          DemoData.players.value = players;
          
          // Check if my own status has changed
          final myId = DemoData.currentUser.value?.id;
          if (myId != null) {
            final meInRoster = players.where((p) => p.profileId == myId);
            if (meInRoster.isNotEmpty) {
              final updatedMe = meInRoster.first;
              if (DemoData.currentPlayerRoster.value?.status != updatedMe.status) {
                DemoData.currentPlayerRoster.value = updatedMe;
              }
            }
          }
        }, onError: (e) => debugPrint("Apex Esports: Player stream error: $e"));
  }

  Future<void> _requestNotificationPermission() async {
    final status = await Permission.notification.status;
    if (status.isDenied) {
      await Permission.notification.request();
    }
  }

  // ── 5 screens: Home | Players | Teams | Matches | Chat ──────────────
  final List<Widget> _playerScreens = [
    const HomeScreen(),
    const RosterScreen(),
    const AttendanceScreen(),
    const MatchesScreen(),
    const ChatListScreen(),
  ];

  final List<Widget> _managerScreens = [
    const HomeScreen(),
    const RosterScreen(),
    const ManagerControlScreen(),
    const MatchesScreen(),
    const ChatListScreen(),
  ];

  // ── Nav item definitions ────────────────────────────────────────────
  static const List<_NavEntry> _navItems = [
    _NavEntry(Icons.home_outlined,           Icons.home_rounded,             "Home"),
    _NavEntry(Icons.people_outline_rounded,  Icons.people_rounded,           "Players"),
    _NavEntry(Icons.hub_outlined,            Icons.hub_rounded,              "Teams"),
    _NavEntry(Icons.sports_esports_outlined, Icons.sports_esports_rounded,   "Matches"),
    _NavEntry(Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded,  "Chat"),
  ];

  @override
  Widget build(BuildContext context) {
    final user = DemoData.currentUser.value;
    final isManager = user?.role == 'manager';
    final screens = isManager ? _managerScreens : _playerScreens;

    return Scaffold(
      extendBody: true,
      body: screens[_currentIndex],
      bottomNavigationBar: _FloatingNavBar(
        currentIndex: _currentIndex,
        items: _navItems,
        onTap: (i) {
          // Clear unread badge when switching to Chat tab (index 4)
          if (i == 4) DemoData.unreadChatCount.value = 0;
          setState(() => _currentIndex = i);
        },
      ),
    );
  }
}

// ── Floating Pill Nav Bar ─────────────────────────────────────────────────
class _FloatingNavBar extends StatelessWidget {
  final int currentIndex;
  final List<_NavEntry> items;
  final ValueChanged<int> onTap;

  const _FloatingNavBar({
    required this.currentIndex,
    required this.items,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).padding.bottom + 14,
        top: 8,
      ),
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          color: const Color(0xFF141414),
          borderRadius: BorderRadius.circular(40),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.50),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.20),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(items.length, (i) {
            final item = items[i];
            final isSelected = currentIndex == i;
            final isChatTab = i == 4;

            return GestureDetector(
              onTap: () => onTap(i),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 230),
                curve: Curves.easeInOut,
                width: 52,
                height: 48,
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: isChatTab
                      ? ValueListenableBuilder<int>(
                          valueListenable: DemoData.unreadChatCount,
                          builder: (_, count, __) => Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                isSelected ? item.filledIcon : item.outlinedIcon,
                                size: 22,
                                color: isSelected
                                    ? const Color(0xFF111111)
                                    : Colors.white.withValues(alpha: 0.55),
                              ),
                              if (count > 0)
                                Positioned(
                                  top: -4,
                                  right: -4,
                                  child: Container(
                                    constraints: const BoxConstraints(minWidth: 16),
                                    height: 16,
                                    padding: const EdgeInsets.symmetric(horizontal: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.redAccent,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                          color: const Color(0xFF141414), width: 2),
                                    ),
                                    child: Center(
                                      child: Text(
                                        count > 99 ? '99+' : '$count',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                          height: 1,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        )
                      : Icon(
                          isSelected ? item.filledIcon : item.outlinedIcon,
                          size: 22,
                          color: isSelected
                              ? const Color(0xFF111111)
                              : Colors.white.withValues(alpha: 0.55),
                        ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

// ── Nav Entry data class ──────────────────────────────────────────────────
class _NavEntry {
  final IconData outlinedIcon;
  final IconData filledIcon;
  final String label;
  const _NavEntry(this.outlinedIcon, this.filledIcon, this.label);
}
