import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme.dart';
import '../core/demo_data.dart';
import '../models/models.dart';
import '../widgets/glass_widgets.dart';
import '../supabase_config.dart';

class RosterScreen extends StatefulWidget {
  const RosterScreen({super.key});

  @override
  State<RosterScreen> createState() => _RosterScreenState();
}

class _RosterScreenState extends State<RosterScreen> {
  bool _isLoading = false;

  Future<void> _onRefresh() async {
    if (SupabaseConfig.useDemoMode.value) {
      await Future.delayed(const Duration(seconds: 1));
      // In demo mode, we just trigger a rebuild or reload samples if needed
    } else {
      await DemoData.syncFromSupabase();
    }
  }

  Future<void> _handleApprove(String playerId) async {
    setState(() => _isLoading = true);
    try {
      if (SupabaseConfig.useDemoMode.value) {
        DemoData.approveJoinRequest(playerId);
      } else {
        final client = SupabaseConfig.client;
        await client.from('players').update({'status': 'active'}).eq('id', playerId);
        await DemoData.syncFromSupabase();
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Player join request approved!"), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to approve: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleReject(String playerId) async {
    setState(() => _isLoading = true);
    try {
      if (SupabaseConfig.useDemoMode.value) {
        DemoData.rejectJoinRequest(playerId);
      } else {
        final client = SupabaseConfig.client;
        await client.from('players').delete().eq('id', playerId);
        await DemoData.syncFromSupabase();
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Player request rejected & removed."), backgroundColor: Colors.redAccent),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to reject: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = DemoData.currentUser.value;
    final isManager = user?.role == 'manager';
    final roster = DemoData.currentPlayerRoster.value;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    final primaryAccent = isDark ? AppTheme.darkAccentCyan : AppTheme.lightAccentBlue;
    final secondaryAccent = isDark ? AppTheme.darkAccentPink : AppTheme.lightAccentPurple;

    final activeTeamId = roster?.teamId ??
        (DemoData.teams.value.isNotEmpty ? DemoData.teams.value.first.id : null);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _onRefresh,
          color: primaryAccent,
          backgroundColor: isDark ? const Color(0xFF1A1D2E) : Colors.white,
          child: ValueListenableBuilder<List<Player>>(
            valueListenable: DemoData.players,
            builder: (context, playersList, _) {
              final populated = DemoData.getPopulatedPlayers(activeTeamId ?? '');
              final activeRoster = populated.where((p) => p.status == 'active' || p.status == 'benched').toList();
              final pendingRequests = populated.where((p) => p.status == 'pending').toList();

              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 8.0),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        "TEAM ROSTER",
                        style: Theme.of(context).textTheme.displayMedium?.copyWith(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                  ),

                  if (isManager && pendingRequests.isNotEmpty) ...[
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.notification_important_outlined, size: 16, color: secondaryAccent),
                                const SizedBox(width: 6),
                                Text(
                                  "PENDING JOIN REQUESTS",
                                  style: TextStyle(
                                    color: secondaryAccent,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: secondaryAccent,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    pendingRequests.length.toString(),
                                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    ),

                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, idx) {
                            final player = pendingRequests[idx];
                            return GlassCard(
                              margin: const EdgeInsets.only(bottom: 12.0),
                              borderGradient: [secondaryAccent.withValues(alpha: 0.4), Colors.transparent],
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 20,
                                    backgroundImage: NetworkImage(player.profile?.avatarUrl ?? ''),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          player.profile?.fullName.toUpperCase() ?? 'NEW RECRUIT',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                        ),
                                        Row(
                                          children: [
                                            Text(
                                              player.inGameName,
                                              style: TextStyle(color: primaryAccent, fontSize: 11, fontWeight: FontWeight.bold),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              "|  Role: ${player.gameRole}",
                                              style: Theme.of(context).textTheme.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.check_circle_outline, color: Colors.green, size: 24),
                                        tooltip: "Approve Player",
                                        onPressed: _isLoading ? null : () => _handleApprove(player.id),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.cancel_outlined, color: Colors.redAccent, size: 24),
                                        tooltip: "Reject Request",
                                        onPressed: _isLoading ? null : () => _handleReject(player.id),
                                      ),
                                    ],
                                  )
                                ],
                              ),
                            );
                          },
                          childCount: pendingRequests.length,
                        ),
                      ),
                    ),
                  ],

                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 12.0),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        "ACTIVE SQUAD",
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                              color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                            ),
                      ),
                    ),
                  ),

                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    sliver: SliverGrid(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 0.85,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, idx) {
                          final player = activeRoster[idx];
                          return GlassCard(
                            padding: EdgeInsets.zero,
                            borderGradient: player.status == 'benched'
                                ? [Colors.grey.withValues(alpha: 0.2), Colors.transparent]
                                : [primaryAccent.withValues(alpha: 0.3), Colors.transparent],
                            child: InkWell(
                              onTap: () => _showPlayerDetails(context, player, isManager),
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    CircleAvatar(
                                      radius: 28,
                                      backgroundImage: NetworkImage(player.profile?.avatarUrl ?? ''),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      player.inGameName.toUpperCase(),
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                      textAlign: TextAlign.center,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      player.gameRole?.toUpperCase() ?? 'MEMBER',
                                      style: TextStyle(
                                        color: primaryAccent,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            "#${player.jerseyNumber}",
                                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        GameStatBadge(
                                          text: player.status,
                                          type: player.status,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                        childCount: activeRoster.length,
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _showPlayerDetails(BuildContext context, Player player, bool isManager) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryAccent = isDark ? AppTheme.darkAccentCyan : AppTheme.lightAccentBlue;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return GlassCard(
          blur: 24,
          borderRadius: 24,
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundImage: NetworkImage(player.profile?.avatarUrl ?? ''),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          player.profile?.fullName.toUpperCase() ?? '',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          player.inGameName.toUpperCase(),
                          style: TextStyle(color: primaryAccent, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  GameStatBadge(text: player.status, type: player.status),
                ],
              ),
              const SizedBox(height: 20),
              
              const Divider(),
              const SizedBox(height: 8),
              
              _buildDetailRow(context, "EMAIL", player.profile?.email ?? 'N/A'),
              const SizedBox(height: 10),
              _buildDetailRow(context, "CONTACT PHONE", player.profile?.phone ?? 'N/A'),
              const SizedBox(height: 10),
              _buildDetailRow(context, "GAME ROLE", player.gameRole ?? 'N/A'),
              const SizedBox(height: 10),
              _buildDetailRow(context, "JERSEY NUMBER", "#${player.jerseyNumber}"),
              const SizedBox(height: 10),
              _buildDetailRow(context, "JOINED CLUB", DateFormat("d MMM yyyy").format(player.joinedAt)),
              
              const SizedBox(height: 8),
              const Divider(),
              
              if (isManager) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: NeonButton(
                        text: player.status == 'benched' ? "Activate" : "Bench Player",
                        height: 38,
                        onPressed: () async {
                          final nextStatus = player.status == 'benched' ? 'active' : 'benched';
                          if (SupabaseConfig.useDemoMode.value) {
                            final list = DemoData.players.value.map((p) => p.id == player.id ? p.copyWith(status: nextStatus) : p).toList();
                            DemoData.players.value = list;
                          } else {
                            await SupabaseConfig.client.from('players').update({'status': nextStatus}).eq('id', player.id);
                            await DemoData.syncFromSupabase();
                          }
                          if (context.mounted) Navigator.pop(context);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: NeonButton(
                        text: "Remove",
                        isSecondary: true,
                        customAccentColor: Colors.redAccent,
                        height: 38,
                        onPressed: () async {
                          if (SupabaseConfig.useDemoMode.value) {
                            final list = DemoData.players.value.map((p) => p.id == player.id ? p.copyWith(status: 'removed') : p).toList();
                            DemoData.players.value = list;
                          } else {
                            await SupabaseConfig.client.from('players').update({'status': 'removed'}).eq('id', player.id);
                            await DemoData.syncFromSupabase();
                          }
                          if (context.mounted) Navigator.pop(context);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(BuildContext context, String title, String val) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 10,
            color: isDark ? AppTheme.darkTextSecondary.withValues(alpha: 0.7) : AppTheme.lightTextSecondary.withValues(alpha: 0.7),
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          val,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
