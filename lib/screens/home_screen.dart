import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../core/theme.dart';
import '../core/demo_data.dart';
import '../models/models.dart';
import '../widgets/glass_widgets.dart';
import 'profile_screen.dart';
import '../supabase_config.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Timer _countdownTimer;
  String _countdownText = "00d : 00h : 00m : 00s";
  String _activeTab = "EXPLORE";

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _countdownTimer.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      final matches = DemoData.matches.value;
      if (matches.isEmpty) {
        setState(() => _countdownText = "No matches scheduled");
        return;
      }
      final upcoming = matches.where((m) => m.status == 'scheduled' || m.status == 'ongoing').toList();
      if (upcoming.isEmpty) {
        setState(() => _countdownText = "No upcoming matches");
        return;
      }
      
      final next = upcoming.first;
      final difference = next.matchDate.difference(DateTime.now());
      
      if (difference.isNegative) {
        setState(() => _countdownText = "MATCH ACTIVE / LIVE");
      } else {
        final d = difference.inDays;
        final h = difference.inHours % 24;
        final m = difference.inMinutes % 60;
        final s = difference.inSeconds % 60;
        setState(() => _countdownText =
            "${d.toString().padLeft(2, '0')}d : ${h.toString().padLeft(2, '0')}h : ${m.toString().padLeft(2, '0')}m : ${s.toString().padLeft(2, '0')}s");
      }
    });
  }

  void _editAnnouncement(Announcement ann) {
    final titleController = TextEditingController(text: ann.title);
    final contentController = TextEditingController(text: ann.content);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1D2E),
        title: Text("Edit Announcement", style: GoogleFonts.poppins(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: "Title", labelStyle: TextStyle(color: Colors.grey)),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: contentController,
              style: const TextStyle(color: Colors.white),
              maxLines: 3,
              decoration: const InputDecoration(labelText: "Content", labelStyle: TextStyle(color: Colors.grey)),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              final newTitle = titleController.text.trim();
              final newContent = contentController.text.trim();
              if (newTitle.isEmpty || newContent.isEmpty) return;

              if (SupabaseConfig.useDemoMode.value) {
                DemoData.updateAnnouncement(id: ann.id, title: newTitle, content: newContent);
              } else {
                await SupabaseConfig.client.from('announcements').update({
                  'title': newTitle,
                  'content': newContent,
                }).eq('id', ann.id);
                await DemoData.syncFromSupabase();
              }
              if (mounted) Navigator.pop(context);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _deleteAnnouncement(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1D2E),
        title: const Text("Delete Announcement?", style: TextStyle(color: Colors.white)),
        content: const Text("This action cannot be undone.", style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete", style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (SupabaseConfig.useDemoMode.value) {
        DemoData.deleteAnnouncement(id);
      } else {
        await SupabaseConfig.client.from('announcements').delete().eq('id', id);
        await DemoData.syncFromSupabase();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = DemoData.currentUser.value;
    final roster = DemoData.currentPlayerRoster.value;
    final isManager = user?.role == 'manager';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryAccent = isDark ? AppTheme.darkAccentCyan : AppTheme.lightAccentBlue;
    final secondaryAccent = isDark ? AppTheme.darkAccentPink : AppTheme.lightAccentPurple;
    final bgColor = isDark ? AppTheme.darkBg : AppTheme.lightBg;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            if (!SupabaseConfig.useDemoMode.value) {
              await DemoData.syncFromSupabase();
            } else {
              await Future.delayed(const Duration(seconds: 1));
              DemoData.loadSampleData();
            }
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Top Header ──────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Home",
                            style: GoogleFonts.poppins(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: isDark ? Colors.white : AppTheme.lightTextPrimary,
                              letterSpacing: 0.5,
                            ),
                          ),
                          Text(
                            "Welcome, ${roster?.inGameName ?? user?.fullName ?? 'Player'} 👋",
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("No new notifications")));
                            },
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 42, height: 42,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
                                    border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.12) : Colors.black.withValues(alpha: 0.08), width: 1),
                                  ),
                                  child: Icon(Icons.notifications_outlined, color: isDark ? Colors.white : AppTheme.lightTextPrimary, size: 20),
                                ),
                                Positioned(
                                  top: 4, right: 4,
                                  child: Container(
                                    width: 9, height: 9,
                                    decoration: BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle, border: Border.all(color: bgColor, width: 1.5)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          GestureDetector(
                            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileScreen())),
                            child: Container(
                              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: primaryAccent.withValues(alpha: 0.5), width: 2)),
                              child: CircleAvatar(
                                radius: 20,
                                backgroundImage: NetworkImage(user?.avatarUrl ?? 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?q=80&w=150&auto=format&fit=crop'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // ── Section: EXPLORE / STATS tabs ────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      _TabChip(
                        label: "EXPLORE",
                        selected: _activeTab == "EXPLORE",
                        accent: primaryAccent,
                        isDark: isDark,
                        onTap: () => setState(() => _activeTab = "EXPLORE"),
                      ),
                      const SizedBox(width: 8),
                      _TabChip(
                        label: isManager ? "ANALYTICS" : "STATS",
                        selected: _activeTab == "STATS",
                        accent: primaryAccent,
                        isDark: isDark,
                        onTap: () => setState(() => _activeTab = "STATS"),
                      ),
                      const SizedBox(width: 8),
                      _TabChip(
                        label: "LINEUP",
                        selected: _activeTab == "LINEUP",
                        accent: primaryAccent,
                        isDark: isDark,
                        onTap: () => setState(() => _activeTab = "LINEUP"),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                if (_activeTab == "EXPLORE") ...[
                  // ── Live / Upcoming Match Hero Card ──────────────────────────
                  ValueListenableBuilder<List<EsportsMatch>>(
                    valueListenable: DemoData.matches,
                    builder: (context, matchList, _) {
                      if (matchList.isEmpty || DemoData.teams.value.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: _EmptyHeroCard(primaryAccent: primaryAccent, secondaryAccent: secondaryAccent, isDark: isDark),
                        );
                      }
                      final nextMatch = matchList.where((m) => m.status == 'scheduled' || m.status == 'ongoing').toList();
                      if (nextMatch.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: _EmptyHeroCard(primaryAccent: primaryAccent, secondaryAccent: secondaryAccent, isDark: isDark),
                        );
                      }
                      final match = nextMatch.first;
                      final isLive = match.status == 'ongoing';
                      final activeTeam = DemoData.teams.value.firstWhere((t) => t.id == match.teamId, orElse: () => DemoData.teams.value.first);

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _HeroMatchCard(activeTeam: activeTeam, nextMatch: match, isLive: isLive, countdownText: _countdownText, primaryAccent: primaryAccent, secondaryAccent: secondaryAccent, isDark: isDark),
                      );
                    },
                  ),
                  const SizedBox(height: 28),

                  // ── Section: Team Players ────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Players", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700, color: isDark ? Colors.white : AppTheme.lightTextPrimary)),
                        Text("See all", style: GoogleFonts.poppins(fontSize: 12, color: primaryAccent, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ValueListenableBuilder<List<Player>>(
                    valueListenable: DemoData.players,
                    builder: (context, playerList, _) {
                      final profileMap = {for (var p in DemoData.profiles) p.id: p};
                      return SizedBox(
                        height: 90,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: playerList.length,
                          itemBuilder: (context, i) {
                            final player = playerList[i];
                            final profile = profileMap[player.profileId];
                            return _PlayerAvatarCircle(name: player.inGameName.split('-').last, avatarUrl: profile?.avatarUrl, isActive: player.status == 'active', primaryAccent: primaryAccent, isDark: isDark);
                          },
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 28),

                  // ── Section: Last News / Announcements ───────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text("Last news", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700, color: isDark ? Colors.white : AppTheme.lightTextPrimary)),
                  ),
                  const SizedBox(height: 14),
                  ValueListenableBuilder<List<Announcement>>(
                    valueListenable: DemoData.announcements,
                    builder: (context, announcements, _) {
                      if (announcements.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text("No announcements yet.", style: Theme.of(context).textTheme.bodyMedium),
                        );
                      }
                      return ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: announcements.length,
                        itemBuilder: (context, i) {
                          final ann = announcements[i];
                          return _NewsCard(
                            ann: ann,
                            isDark: isDark,
                            primaryAccent: primaryAccent,
                            isManager: isManager,
                            onEdit: () => _editAnnouncement(ann),
                            onDelete: () => _deleteAnnouncement(ann.id),
                          );
                        },
                      );
                    },
                  ),
                ] else if (_activeTab == "STATS") ...[
                  // ── Analytics / Stats Section ──────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(isManager ? "Club Analytics" : "Team Performance", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700, color: isDark ? Colors.white : AppTheme.lightTextPrimary)),
                        const SizedBox(height: 16),
                        if (isManager) ...[
                          _buildManagerAnalytics(primaryAccent, secondaryAccent, isDark),
                        ] else ...[
                          _buildPlayerStats(primaryAccent, isDark),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildManagerAnalytics(Color primary, Color secondary, bool isDark) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _StatBox(label: "TOTAL PLAYERS", value: DemoData.players.value.length.toString(), icon: Icons.people, color: primary, isDark: isDark)),
            const SizedBox(width: 16),
            Expanded(child: _StatBox(label: "TOTAL TEAMS", value: DemoData.teams.value.length.toString(), icon: Icons.hub, color: secondary, isDark: isDark)),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _StatBox(label: "MATCHES WON", value: DemoData.matches.value.where((m) => m.result == 'win').length.toString(), icon: Icons.emoji_events, color: Colors.amber, isDark: isDark)),
            const SizedBox(width: 16),
            Expanded(child: _StatBox(label: "PENDING REQS", value: DemoData.players.value.where((p) => p.status == 'pending').length.toString(), icon: Icons.pending_actions, color: Colors.orange, isDark: isDark)),
          ],
        ),
        const SizedBox(height: 24),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Recent Performance", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 12),
              _buildPerformanceBar("Valorant Squad", 0.85, primary),
              const SizedBox(height: 8),
              _buildPerformanceBar("MLBB Academy", 0.60, secondary),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPlayerStats(Color primary, bool isDark) {
    return Column(
      children: [
        _StatBox(label: "YOUR PERFORMANCE RANK", value: "ELITE II", icon: Icons.military_tech, color: primary, isDark: isDark, width: double.infinity),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            children: [
              _buildDetailRow("Matches Played", "42", isDark),
              const Divider(),
              _buildDetailRow("Win Rate", "68%", isDark),
              const Divider(),
              _buildDetailRow("K/D Ratio", "1.45", isDark),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPerformanceBar(String team, double value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(team, style: const TextStyle(fontSize: 12)), Text("${(value * 100).toInt()}%")]),
        const SizedBox(height: 4),
        LinearProgressIndicator(value: value, backgroundColor: color.withValues(alpha: 0.1), valueColor: AlwaysStoppedAnimation(color), minHeight: 6),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(label, style: TextStyle(color: isDark ? Colors.white70 : Colors.black54)), Text(value, style: const TextStyle(fontWeight: FontWeight.bold))]),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool isDark;
  final double? width;

  const _StatBox({required this.label, required this.value, required this.icon, required this.color, required this.isDark, this.width});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? color.withValues(alpha: 0.1) : color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 12),
          Text(value, style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
          Text(label, style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600, color: color, letterSpacing: 1.0)),
        ],
      ),
    );
  }
}

class _EmptyHeroCard extends StatelessWidget {
  final Color primaryAccent;
  final Color secondaryAccent;
  final bool isDark;
  const _EmptyHeroCard({required this.primaryAccent, required this.secondaryAccent, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(colors: [primaryAccent.withValues(alpha: 0.18), secondaryAccent.withValues(alpha: 0.10)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        border: Border.all(color: primaryAccent.withValues(alpha: 0.25), width: 1.2),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.sports_esports_outlined, size: 44, color: primaryAccent.withValues(alpha: 0.6)),
            const SizedBox(height: 12),
            Text("No matches scheduled yet", style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600, color: isDark ? Colors.white70 : Colors.black54)),
            const SizedBox(height: 4),
            Text("Check back after your manager adds a match", style: GoogleFonts.poppins(fontSize: 11, color: isDark ? Colors.white38 : Colors.black38), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _HeroMatchCard extends StatelessWidget {
  final Team activeTeam;
  final EsportsMatch nextMatch;
  final bool isLive;
  final String countdownText;
  final Color primaryAccent;
  final Color secondaryAccent;
  final bool isDark;

  const _HeroMatchCard({required this.activeTeam, required this.nextMatch, required this.isLive, required this.countdownText, required this.primaryAccent, required this.secondaryAccent, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: (isLive ? secondaryAccent : primaryAccent).withValues(alpha: 0.22), blurRadius: 24, offset: const Offset(0, 8))]),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Image.network('https://images.unsplash.com/photo-1542751371-adc38448a05e?q=80&w=700&auto=format&fit=crop', width: double.infinity, height: double.infinity, fit: BoxFit.cover),
            Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.black.withValues(alpha: 0.85), Colors.black.withValues(alpha: 0.45)], begin: Alignment.bottomCenter, end: Alignment.topCenter))),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: isLive ? Colors.red.shade700 : Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)), child: Row(mainAxisSize: MainAxisSize.min, children: [if (isLive) ...[Container(width: 6, height: 6, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)), const SizedBox(width: 5)], Text(isLive ? "LIVE" : "UPCOMING", style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.0))])),
                    Text(activeTeam.gameTitle.toUpperCase(), style: const TextStyle(color: AppTheme.darkAccentPink, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
                  ]),
                  Text(isLive ? "MATCH\nDAY LIVE" : "NEXT\nMATCH", style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white, height: 1.1)),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("${activeTeam.name}  vs  ${nextMatch.opponentName}", style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis), const SizedBox(height: 2), Text(DateFormat("EEE, d MMM · h:mm a").format(nextMatch.matchDate), style: const TextStyle(color: Colors.white60, fontSize: 10))])),
                    const SizedBox(width: 8),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.white.withValues(alpha: 0.2))), child: Text(isLive ? "UNDERWAY" : countdownText, style: TextStyle(color: isLive ? AppTheme.darkAccentGreen : AppTheme.darkAccentPink, fontSize: 10, fontWeight: FontWeight.bold, fontFamily: 'monospace'))),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerAvatarCircle extends StatelessWidget {
  final String name;
  final String? avatarUrl;
  final bool isActive;
  final Color primaryAccent;
  final bool isDark;
  const _PlayerAvatarCircle({required this.name, required this.avatarUrl, required this.isActive, required this.primaryAccent, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 14),
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: isActive ? primaryAccent.withValues(alpha: 0.6) : Colors.grey.withValues(alpha: 0.3), width: 2)),
                child: CircleAvatar(radius: 28, backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl!) : null, backgroundColor: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06), child: avatarUrl == null ? Icon(Icons.person, color: isDark ? Colors.white54 : Colors.black38) : null),
              ),
              if (isActive) Positioned(bottom: 2, right: 2, child: Container(width: 10, height: 10, decoration: BoxDecoration(color: AppTheme.darkAccentGreen, shape: BoxShape.circle, border: Border.all(color: isDark ? AppTheme.darkBg : AppTheme.lightBg, width: 1.5)))),
            ],
          ),
          const SizedBox(height: 6),
          Text(name, style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w600, color: isDark ? Colors.white70 : AppTheme.lightTextPrimary)),
        ],
      ),
    );
  }
}

class _NewsCard extends StatelessWidget {
  final Announcement ann;
  final bool isDark;
  final Color primaryAccent;
  final bool isManager;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _NewsCard({required this.ann, required this.isDark, required this.primaryAccent, required this.isManager, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(ann.title, style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700, color: isDark ? Colors.white : AppTheme.lightTextPrimary, height: 1.3), maxLines: 2, overflow: TextOverflow.ellipsis),
                ),
                if (isManager)
                  PopupMenuButton<String>(
                    onSelected: (val) {
                      if (val == 'edit') onEdit();
                      if (val == 'delete') onDelete();
                    },
                    icon: const Icon(Icons.more_vert, size: 18),
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'edit', child: Text("Edit")),
                      const PopupMenuItem(value: 'delete', child: Text("Delete", style: TextStyle(color: Colors.redAccent))),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(ann.content, style: GoogleFonts.poppins(fontSize: 11, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary, height: 1.4), maxLines: 3, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            Text(DateFormat("d MMMM yyyy").format(ann.createdAt), style: GoogleFonts.poppins(fontSize: 10, color: primaryAccent, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final bool isDark;
  final VoidCallback onTap;
  const _TabChip({required this.label, required this.selected, required this.accent, required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(color: selected ? accent : (isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.05)), borderRadius: BorderRadius.circular(20)),
        child: Text(label, style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w700, color: selected ? Colors.white : (isDark ? Colors.white54 : Colors.black45), letterSpacing: 0.5)),
      ),
    );
  }
}
