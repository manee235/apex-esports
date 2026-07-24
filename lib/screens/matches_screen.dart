import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme.dart';
import '../core/demo_data.dart';
import '../models/models.dart';
import '../widgets/glass_widgets.dart';
// ignore: unused_import
import '../supabase_config.dart';

class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key});

  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryAccent = isDark ? AppTheme.darkAccentCyan : AppTheme.lightAccentBlue;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 8.0),
              child: Text(
                "MATCHES HUB",
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            
            // Modern glass tab bar container
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: GlassCard(
                blur: 8,
                borderRadius: 12,
                padding: EdgeInsets.zero,
                child: TabBar(
                  controller: _tabController,
                  indicatorColor: primaryAccent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  labelColor: primaryAccent,
                  unselectedLabelColor: isDark ? Colors.white30 : Colors.black38,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1.0),
                  tabs: const [
                    Tab(text: "LIVE & UPCOMING"),
                    Tab(text: "MATCH HISTORY"),
                  ],
                ),
              ),
            ),
            
            Expanded(
              child: ValueListenableBuilder<List<EsportsMatch>>(
                valueListenable: DemoData.matches,
                builder: (context, matchRules, _) {
                  return TabBarView(
                    controller: _tabController,
                    children: [
                      // LIVE & UPCOMING TAB
                      _buildMatchList(
                        context,
                        matchRules.where((m) => m.status == 'scheduled' || m.status == 'ongoing').toList(),
                        isHistory: false,
                      ),
                      
                      // MATCH HISTORY TAB
                      _buildMatchList(
                        context,
                        matchRules.where((m) => m.status == 'completed' || m.status == 'cancelled').toList(),
                        isHistory: true,
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMatchList(BuildContext context, List<EsportsMatch> list, {required bool isHistory}) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.sports_esports_outlined, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(
              isHistory ? "No past matches on record." : "No upcoming matches scheduled.",
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final match = list[index];
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final primaryAccent = isDark ? AppTheme.darkAccentCyan : AppTheme.lightAccentBlue;
        final secondaryAccent = isDark ? AppTheme.darkAccentPink : AppTheme.lightAccentPurple;
        final isLive = match.status == 'ongoing';

        // Fetch team name safely
        final activeTeam = DemoData.teams.value.isNotEmpty
            ? DemoData.teams.value.firstWhere(
                (t) => t.id == match.teamId,
                orElse: () => DemoData.teams.value.first,
              )
            : Team(
                id: '',
                name: 'Unknown Team',
                gameTitle: 'Unknown Game',
                managerId: '',
                createdAt: DateTime.now(),
                updatedAt: DateTime.now(),
              );

        return GlassCard(
          margin: const EdgeInsets.only(bottom: 16.0),
          showGlow: isLive,
          borderGradient: isLive
              ? [secondaryAccent, primaryAccent]
              : null,
          child: InkWell(
            onTap: () => _showMatchDetails(context, match, activeTeam),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(4.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        activeTeam.gameTitle.toUpperCase(),
                        style: TextStyle(
                          color: primaryAccent,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                      GameStatBadge(
                        text: match.status,
                        type: match.status,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Score / VS Visualizer
                  Row(
                    children: [
                      // Team Logo placeholder
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: primaryAccent.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.shield_outlined, size: 22, color: primaryAccent),
                      ),
                      const SizedBox(width: 12),
                      
                      // VS Details
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activeTeam.name.toUpperCase(),
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const Text(
                              "VS",
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.grey),
                            ),
                            Text(
                              match.opponentName.toUpperCase(),
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      
                      // Scores if live or completed
                      if (match.status == 'completed' || match.status == 'ongoing') ...[
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              match.result == 'win' ? "WIN" : match.result == 'loss' ? "LOSS" : "PLAYING",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: match.result == 'win' ? Colors.green : match.result == 'loss' ? Colors.red : primaryAccent,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                match.scoreSummary?.split(' ').first ?? '—',
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  const Divider(),
                  const SizedBox(height: 4),
                  
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.calendar_month_outlined, size: 14, color: isDark ? Colors.white38 : Colors.black38),
                          const SizedBox(width: 6),
                          Text(
                            DateFormat("d MMM, hh:mm a").format(match.matchDate),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                      if (match.venue != null)
                        Row(
                          children: [
                            Icon(Icons.location_on_outlined, size: 14, color: isDark ? Colors.white38 : Colors.black38),
                            const SizedBox(width: 4),
                            Text(
                              match.venue!.length > 18 ? "${match.venue!.substring(0, 15)}..." : match.venue!,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showMatchDetails(BuildContext context, EsportsMatch match, Team team) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryAccent = isDark ? AppTheme.darkAccentCyan : AppTheme.lightAccentBlue;
    final secondaryAccent = isDark ? AppTheme.darkAccentPink : AppTheme.lightAccentPurple;
    final user = DemoData.currentUser.value;
    final isManager = user?.role == 'manager';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return GlassCard(
              blur: 24,
              borderRadius: 24,
              padding: const EdgeInsets.all(24.0),
              margin: const EdgeInsets.only(top: 100), // Height padding
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Pull Indicator
                    Center(
                      child: Container(
                        width: 50,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white.withValues(alpha: 0.24) : Colors.black.withValues(alpha: 0.24),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    // Match visual versus header
                    Center(
                      child: Column(
                        children: [
                          Text(
                            team.gameTitle.toUpperCase(),
                            style: TextStyle(
                              color: primaryAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              Column(
                                children: [
                                  CircleAvatar(
                                    radius: 26,
                                    backgroundColor: primaryAccent.withValues(alpha: 0.12),
                                    child: Icon(Icons.shield_outlined, size: 28, color: primaryAccent),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    team.name.split(' ').last.toUpperCase(),
                                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                                  ),
                                ],
                              ),
                              const Text(
                                "VS",
                                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.grey),
                              ),
                              Column(
                                children: [
                                  CircleAvatar(
                                    radius: 26,
                                    backgroundColor: secondaryAccent.withValues(alpha: 0.12),
                                    child: Icon(Icons.shield_outlined, size: 28, color: secondaryAccent),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    match.opponentName.split(' ').last.toUpperCase(),
                                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          
                          // Scores summary if played
                          if (match.status == 'completed' || match.status == 'ongoing') ...[
                            const SizedBox(height: 18),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    match.scoreSummary?.split(' (').first ?? '—',
                                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 32, letterSpacing: 4),
                                  ),
                                  if (match.scoreSummary != null && match.scoreSummary!.contains('('))
                                    Text(
                                      match.scoreSummary!.substring(match.scoreSummary!.indexOf('(') + 1, match.scoreSummary!.length - 1),
                                      style: Theme.of(context).textTheme.bodySmall,
                                      textAlign: TextAlign.center,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    
                    // Match Details Info rows
                    const Divider(),
                    const SizedBox(height: 8),
                    _buildInfoRow(context, "STATUS", match.status.toUpperCase(), badgeType: match.status),
                    const SizedBox(height: 12),
                    _buildInfoRow(context, "DATE", DateFormat("EEEE, d MMMM yyyy").format(match.matchDate)),
                    const SizedBox(height: 12),
                    _buildInfoRow(context, "TIME", DateFormat("hh:mm a").format(match.matchDate)),
                    const SizedBox(height: 12),
                    _buildInfoRow(context, "VENUE", match.venue ?? "N/A"),
                    const SizedBox(height: 8),
                    const Divider(),
                    const SizedBox(height: 20),
                    
                    // Match Lineup Section
                    Text(
                      "EXPECTED LINEUP",
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                            color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                          ),
                    ),
                    const SizedBox(height: 12),
                    
                    // Display team players list as lineup
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: DemoData.getPopulatedPlayers(team.id).length,
                      itemBuilder: (context, idx) {
                        final player = DemoData.getPopulatedPlayers(team.id)[idx];
                        if (player.status == 'removed') return const SizedBox.shrink();
                        
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                          decoration: BoxDecoration(
                            color: player.status == 'benched' 
                                ? Colors.transparent 
                                : (isDark ? Colors.white.withValues(alpha: 0.03) : Colors.black.withValues(alpha: 0.03)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 12,
                                    backgroundImage: NetworkImage(player.profile?.avatarUrl ?? ''),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    player.inGameName.toUpperCase(),
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  const SizedBox(width: 8),
                                  if (player.status == 'benched')
                                    const GameStatBadge(text: "bench", type: "benched"),
                                ],
                              ),
                              Text(
                                player.gameRole ?? 'Roster',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    
                    // Manager Match Control Console
                    if (isManager) ...[
                      const SizedBox(height: 28),
                      const Divider(),
                      const SizedBox(height: 16),
                      Text(
                        "MANAGER CONTROLS",
                        style: TextStyle(
                          color: secondaryAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      
                      Row(
                        children: [
                          Expanded(
                            child: NeonButton(
                              text: "Score Match",
                              height: 40,
                              onPressed: () {
                                Navigator.pop(context);
                                _showUpdateScoreDialog(context, match);
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: NeonButton(
                              text: match.status == 'ongoing' ? "End Match" : "Set Live",
                              isSecondary: true,
                              height: 40,
                              onPressed: () {
                                final nextStatus = match.status == 'ongoing' ? 'completed' : 'ongoing';
                                final nextResult = match.status == 'ongoing' ? 'draw' : 'pending';
                                
                                DemoData.updateMatch(
                                  matchId: match.id,
                                  status: nextStatus,
                                  result: nextResult,
                                  scoreSummary: match.status == 'ongoing' ? '0 - 0' : null,
                                );
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text("Match updated to $nextStatus")),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildInfoRow(BuildContext context, String title, String value, {String? badgeType}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 11,
            color: isDark ? AppTheme.darkTextSecondary.withValues(alpha: 0.7) : AppTheme.lightTextSecondary.withValues(alpha: 0.7),
            fontWeight: FontWeight.bold,
          ),
        ),
        if (badgeType != null)
          GameStatBadge(text: value, type: badgeType)
        else
          Text(
            value,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.bold),
          ),
      ],
    );
  }

  void _showUpdateScoreDialog(BuildContext context, EsportsMatch match) {
    final scoreController = TextEditingController(text: match.scoreSummary ?? '');
    String selectedResult = match.result == 'pending' ? 'win' : match.result;
    String selectedStatus = match.status;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Theme.of(context).brightness == Brightness.dark ? AppTheme.darkSurface : AppTheme.lightSurface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text("RECORD MATCH RESULTS"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Status selector
                    const Text("MATCH STATUS", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    DropdownButton<String>(
                      value: selectedStatus,
                      isExpanded: true,
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            selectedStatus = val;
                          });
                        }
                      },
                      items: const [
                        DropdownMenuItem(value: 'scheduled', child: Text("Scheduled")),
                        DropdownMenuItem(value: 'ongoing', child: Text("Ongoing (Live)")),
                        DropdownMenuItem(value: 'completed', child: Text("Completed")),
                        DropdownMenuItem(value: 'cancelled', child: Text("Cancelled")),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Result Selector
                    const Text("OUTCOME RESULT", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    DropdownButton<String>(
                      value: selectedResult,
                      isExpanded: true,
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            selectedResult = val;
                          });
                        }
                      },
                      items: const [
                        DropdownMenuItem(value: 'win', child: Text("Win")),
                        DropdownMenuItem(value: 'loss', child: Text("Loss")),
                        DropdownMenuItem(value: 'draw', child: Text("Draw")),
                        DropdownMenuItem(value: 'pending', child: Text("Pending")),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Score summary input
                    TextField(
                      controller: scoreController,
                      decoration: const InputDecoration(
                        labelText: "SCORE SUMMARY",
                        hintText: "e.g. 2 - 1 (Split: 13-10, Lotus: 11-13)",
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("CANCEL"),
                ),
                TextButton(
                  onPressed: () {
                    DemoData.updateMatch(
                      matchId: match.id,
                      status: selectedStatus,
                      result: selectedResult,
                      scoreSummary: scoreController.text.trim().isEmpty ? null : scoreController.text.trim(),
                    );
                    Navigator.pop(context);
                  },
                  child: const Text("SAVE RESULTS"),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
