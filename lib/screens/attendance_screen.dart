import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme.dart';
import '../core/demo_data.dart';
import '../models/models.dart';
import '../widgets/glass_widgets.dart';
import '../supabase_config.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  EsportsMatch? _selectedMatch;
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final user = DemoData.currentUser.value;
    final isManager = user?.role == 'manager';
    final roster = DemoData.currentPlayerRoster.value;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    final primaryAccent = isDark ? AppTheme.darkAccentCyan : AppTheme.lightAccentBlue;
    final secondaryAccent = isDark ? AppTheme.darkAccentPink : AppTheme.lightAccentPurple;

    final activeTeamId = roster?.teamId ?? DemoData.teams.value.first.id;

    return Scaffold(
      body: SafeArea(
        child: ValueListenableBuilder<List<EsportsMatch>>(
          valueListenable: DemoData.matches,
          builder: (context, matchRules, _) {
            // Find matches for the active team
            final teamMatches = matchRules.where((m) => m.teamId == activeTeamId).toList();
            final completedMatches = teamMatches.where((m) => m.status == 'completed').toList();

            return ValueListenableBuilder<Map<String, List<Attendance>>>(
              valueListenable: DemoData.attendance,
              builder: (context, attendanceDb, _) {
                
                // ==========================================
                // MANAGER ATTENDANCE SCREEN
                // ==========================================
                if (isManager) {
                  // Pre-select first completed match if none selected
                  if (_selectedMatch == null && completedMatches.isNotEmpty) {
                    _selectedMatch = completedMatches.first;
                  }

                  final playersList = DemoData.getPopulatedPlayers(activeTeamId)
                      .where((p) => p.status == 'active' || p.status == 'benched')
                      .toList();

                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "MARK ATTENDANCE",
                          style: Theme.of(context).textTheme.displayMedium?.copyWith(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "Mark player check-in statuses for team match records.",
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 20),

                        // Dropdown Selector for completed matches
                        const Text("SELECT MATCH EVENT", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        if (completedMatches.isEmpty) ...[
                          Text("No completed matches to record attendance for.", style: Theme.of(context).textTheme.bodySmall),
                        ] else ...[
                          GlassCard(
                            padding: EdgeInsets.zero,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16.0),
                              child: DropdownButton<EsportsMatch>(
                                value: _selectedMatch,
                                isExpanded: true,
                                underline: const SizedBox.shrink(),
                                onChanged: (match) {
                                  setState(() {
                                    _selectedMatch = match;
                                  });
                                },
                                items: completedMatches.map((m) {
                                  return DropdownMenuItem<EsportsMatch>(
                                    value: m,
                                    child: Text(
                                      "VS ${m.opponentName.toUpperCase()} — ${DateFormat('d MMM yy').format(m.matchDate)}",
                                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          
                          if (_selectedMatch != null) ...[
                            // Players attendance marking table list
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "PLAYER ROSTER",
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.5,
                                        color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                                      ),
                                ),
                                Text(
                                  "STATUS SELECTOR",
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.0,
                                        color: isDark ? AppTheme.darkTextSecondary.withValues(alpha: 0.5) : AppTheme.lightTextSecondary.withValues(alpha: 0.5),
                                      ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: playersList.length,
                              itemBuilder: (context, index) {
                                final player = playersList[index];
                                
                                // Find current status
                                final matchAttendanceList = attendanceDb[_selectedMatch!.id] ?? [];
                                final playerAttendance = matchAttendanceList.firstWhere(
                                  (a) => a.playerId == player.id,
                                  orElse: () => Attendance(
                                    id: '',
                                    matchId: _selectedMatch!.id,
                                    playerId: player.id,
                                    status: 'present',
                                    createdAt: DateTime.now(),
                                  ),
                                );

                                return GlassCard(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 16,
                                        backgroundImage: NetworkImage(player.profile?.avatarUrl ?? ''),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              player.inGameName.toUpperCase(),
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                            ),
                                            Text(
                                              playerAttendance.notes ?? 'No notes logged',
                                              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                      
                                      // Status Buttons Selector
                                      _buildStatusButton(context, playerAttendance, 'present', Icons.check_circle_outline, Colors.green),
                                      _buildStatusButton(context, playerAttendance, 'late', Icons.alarm, const Color(0xFFFFB800)),
                                      _buildStatusButton(context, playerAttendance, 'absent', Icons.cancel_outlined, Colors.redAccent),
                                      _buildStatusButton(context, playerAttendance, 'excused', Icons.watch_later_outlined, primaryAccent),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ],
                    ),
                  );
                }

                // ==========================================
                // PLAYER PERSONAL ATTENDANCE VIEW
                // ==========================================
                final playerRosterRow = roster;
                if (playerRosterRow == null) {
                  return const Center(child: Text("Not connected to a roster."));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: completedMatches.length,
                  itemBuilder: (context, index) {
                    final match = completedMatches[index];
                    final activeTeam = DemoData.teams.value.firstWhere((t) => t.id == match.teamId, orElse: () => DemoData.teams.value.first);
                    
                    // Find player's attendance row for this match
                    final matchAttendanceList = attendanceDb[match.id] ?? [];
                    final attendanceRow = matchAttendanceList.firstWhere(
                      (a) => a.playerId == playerRosterRow.id,
                      orElse: () => Attendance(
                        id: '',
                        matchId: match.id,
                        playerId: playerRosterRow.id,
                        status: 'present',
                        createdAt: DateTime.now(),
                      ),
                    );

                    return GlassCard(
                      margin: const EdgeInsets.only(bottom: 14),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: primaryAccent.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.shield_outlined, size: 20, color: primaryAccent),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "VS ${match.opponentName.toUpperCase()}",
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                Text(
                                  DateFormat("d MMMM yyyy").format(match.matchDate),
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
                                ),
                                if (attendanceRow.notes != null && attendanceRow.notes!.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    "Note: ${attendanceRow.notes}",
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          fontSize: 11,
                                          fontStyle: FontStyle.italic,
                                        ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          GameStatBadge(
                            text: attendanceRow.status,
                            type: attendanceRow.status,
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildStatusButton(
    BuildContext context,
    Attendance playerAttendance,
    String status,
    IconData icon,
    Color color,
  ) {
    final isSelected = playerAttendance.status == status;
    
    return IconButton(
      icon: Icon(
        icon, 
        color: isSelected ? color : Colors.grey.withValues(alpha: 0.35),
        size: isSelected ? 24 : 18,
      ),
      tooltip: status.toUpperCase(),
      onPressed: () {
        if (isSelected) {
          // Open edit notes popup
          _showNotesDialog(context, playerAttendance);
        } else {
          // Change status
          _updateAttendanceStatus(playerAttendance.matchId, playerAttendance.playerId, status, playerAttendance.notes);
        }
      },
    );
  }

  void _showNotesDialog(BuildContext context, Attendance att) {
    final noteController = TextEditingController(text: att.notes ?? '');
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).brightness == Brightness.dark ? AppTheme.darkSurface : AppTheme.lightSurface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text("ATTENDANCE LOG NOTES"),
          content: TextField(
            controller: noteController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: "Enter Log Note",
              hintText: "e.g. delayed due to traffic / laptop setup",
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("CANCEL"),
            ),
            TextButton(
              onPressed: () {
                _updateAttendanceStatus(att.matchId, att.playerId, att.status, noteController.text.trim().isEmpty ? null : noteController.text.trim());
                Navigator.pop(context);
              },
              child: const Text("SAVE NOTE"),
            ),
          ],
        );
      },
    );
  }

  Future<void> _updateAttendanceStatus(String matchId, String playerId, String status, String? notes) async {
    setState(() => _isLoading = true);
    
    try {
      if (SupabaseConfig.useDemoMode.value) {
        DemoData.markRosterAttendance(
          matchId: matchId,
          playerId: playerId,
          status: status,
          notes: notes,
        );
      } else {
        final client = SupabaseConfig.client;
        
        // Check if row already exists
        final existing = await client.from('attendance')
            .select()
            .eq('match_id', matchId)
            .eq('player_id', playerId)
            .maybeSingle();

        if (existing != null) {
          await client.from('attendance').update({
            'status': status,
            'notes': notes,
            'marked_by': DemoData.currentUser.value!.id,
          }).eq('id', existing['id']);
        } else {
          await client.from('attendance').insert({
            'match_id': matchId,
            'player_id': playerId,
            'status': status,
            'notes': notes,
            'marked_by': DemoData.currentUser.value!.id,
          });
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to save attendance: $e")),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }
}
