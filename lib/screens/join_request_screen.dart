import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/demo_data.dart';
import '../widgets/glass_widgets.dart';
import '../supabase_config.dart';
import '../models/models.dart';
import 'auth_screen.dart';

class JoinRequestScreen extends StatefulWidget {
  const JoinRequestScreen({super.key});

  @override
  State<JoinRequestScreen> createState() => _JoinRequestScreenState();
}

class _JoinRequestScreenState extends State<JoinRequestScreen> {
  Team? _selectedTeam;
  final _formKey = GlobalKey<FormState>();
  final _ignController = TextEditingController();
  final _roleController = TextEditingController();
  final _jerseyController = TextEditingController();

  bool _isLoading = false;
  bool _teamsLoading = false;
  String? _errorMessage;

  // Live teams fetched from Supabase (have real UUIDs)
  List<Team> _liveTeams = [];

  List<Team> get _teams =>
      SupabaseConfig.useDemoMode.value ? DemoData.teams.value : _liveTeams;

  @override
  void initState() {
    super.initState();
    if (!SupabaseConfig.useDemoMode.value) {
      _loadTeamsFromSupabase();
    }
  }

  Future<void> _loadTeamsFromSupabase() async {
    setState(() => _teamsLoading = true);
    try {
      final client = SupabaseConfig.client;
      final res = await client.from('teams').select();
      final rows = res as List<dynamic>;
      setState(() {
        _liveTeams = rows
            .map((row) => Team.fromJson(row as Map<String, dynamic>))
            .toList();
        _teamsLoading = false;
      });
    } catch (e) {
      setState(() {
        _teamsLoading = false;
        _errorMessage = 'Failed to load teams: ${e.toString().replaceAll("Exception: ", "")}';
      });
    }
  }

  @override
  void dispose() {
    _ignController.dispose();
    _roleController.dispose();
    _jerseyController.dispose();
    super.dispose();
  }

  Future<void> _submitRequest() async {
    if (_selectedTeam == null) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final ign = _ignController.text.trim();
    final role = _roleController.text.trim();
    final jersey = int.tryParse(_jerseyController.text.trim());

    try {
      if (SupabaseConfig.useDemoMode.value) {
        DemoData.submitJoinRequest(
          teamId: _selectedTeam!.id,
          inGameName: ign,
          gameRole: role,
          jerseyNumber: jersey ?? 0,
        );
        setState(() => _isLoading = false);
        if (mounted) AuthScreen.resolveNavigation(context);
      } else {
        final client = SupabaseConfig.client;
        final profile = DemoData.currentUser.value!;

        await client.from('players').insert({
          'profile_id': profile.id,
          'team_id': _selectedTeam!.id, // Now a real UUID from Supabase
          'in_game_name': ign,
          'game_role': role,
          'jersey_number': jersey,
          'status': 'pending',
        });

        // Reload roster from DB
        final rosterRes = await client
            .from('players')
            .select()
            .eq('profile_id', profile.id)
            .single();
        DemoData.currentPlayerRoster.value = Player.fromJson(
          rosterRes as Map<String, dynamic>,
          userProfile: profile,
        );

        setState(() => _isLoading = false);
        if (mounted) AuthScreen.resolveNavigation(context);
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceAll("Exception: ", "");
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryAccent = isDark ? AppTheme.darkAccentCyan : AppTheme.lightAccentBlue;
    final secondaryAccent = isDark ? AppTheme.darkAccentPink : AppTheme.lightAccentPurple;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "JOIN A CLUB TEAM",
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: 2.0,
              ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_outlined),
            onPressed: () {
              DemoData.logout();
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const AuthScreen()),
              );
            },
          )
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "APPLY FOR ROSTER ADMISSION",
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                "Choose a team and fill in your details. Roster entry requires manager approval.",
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 28),
              
              if (_selectedTeam == null) ...[
                Text(
                  "SELECT A TEAM",
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                        color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                      ),
                ),
                const SizedBox(height: 12),

                // Show loading spinner while fetching live teams
                if (_teamsLoading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32.0),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (_teams.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Text(
                        "No teams found. Ask your manager to create a team first.",
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  )
                else
                  // List of Teams (using real UUIDs in live mode)
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _teams.length,
                    itemBuilder: (context, index) {
                      final team = _teams[index];
                      return GlassCard(
                        margin: const EdgeInsets.only(bottom: 16),
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _selectedTeam = team;
                              _ignController.text =
                                  DemoData.currentUser.value?.fullName.split(' ').first ?? '';
                            });
                          },
                          child: Row(
                            children: [
                              Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  color: primaryAccent.withValues(alpha: 0.15),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: team.logoUrl != null
                                      ? Image.network(team.logoUrl!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => Icon(
                                              Icons.shield,
                                              color: primaryAccent))
                                      : Icon(Icons.shield, color: primaryAccent),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      team.name.toUpperCase(),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    Text(
                                      team.gameTitle.toUpperCase(),
                                      style: TextStyle(
                                        color: primaryAccent,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.0,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      team.description ?? '',
                                      style: Theme.of(context).textTheme.bodySmall,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.arrow_forward_ios,
                                  size: 16, color: primaryAccent),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ] else ...[
                // Team details header
                GlassCard(
                  margin: const EdgeInsets.only(bottom: 24),
                  borderGradient: [primaryAccent.withValues(alpha: 0.4), secondaryAccent.withValues(alpha: 0.2)],
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          image: DecorationImage(
                            image: NetworkImage(_selectedTeam!.logoUrl ?? ''),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "APPLYING FOR ${_selectedTeam!.name.toUpperCase()}",
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            Text(
                              _selectedTeam!.gameTitle.toUpperCase(),
                              style: TextStyle(
                                color: primaryAccent,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _selectedTeam = null;
                          });
                        },
                        child: const Text("CHANGE"),
                      ),
                    ],
                  ),
                ),
                
                // Form Inputs for Roster
                Form(
                  key: _formKey,
                  child: GlassCard(
                    showGlow: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "ROSTER ADMISSION APPLICATION",
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.0,
                              ),
                        ),
                        const SizedBox(height: 20),
                        
                        GlassInput(
                          label: "In-Game Name (IGN)",
                          hint: "e.g. Viper-Leo",
                          prefixIcon: Icons.videogame_asset_outlined,
                          controller: _ignController,
                          validator: (val) => val == null || val.trim().isEmpty ? "IGN is required" : null,
                        ),
                        const SizedBox(height: 16),
                        
                        GlassInput(
                          label: "Game Role",
                          hint: "e.g. Duelist, Initiator, support",
                          prefixIcon: Icons.switch_account_outlined,
                          controller: _roleController,
                          validator: (val) => val == null || val.trim().isEmpty ? "Role is required" : null,
                        ),
                        const SizedBox(height: 16),
                        
                        GlassInput(
                          label: "Requested Jersey Number",
                          hint: "e.g. 7",
                          prefixIcon: Icons.checkroom_outlined,
                          keyboardType: TextInputType.number,
                          controller: _jerseyController,
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) return "Jersey number is required";
                            if (int.tryParse(val) == null) return "Must be a valid integer";
                            return null;
                          },
                        ),
                        
                        if (_errorMessage != null) ...[
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                            ),
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                        
                        const SizedBox(height: 28),
                        
                        NeonButton(
                          width: double.infinity,
                          text: "Submit Join Request",
                          isLoading: _isLoading,
                          onPressed: _submitRequest,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
