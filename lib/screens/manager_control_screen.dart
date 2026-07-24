import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme.dart';
import '../core/demo_data.dart';
import '../models/models.dart';
import '../widgets/glass_widgets.dart';
import '../supabase_config.dart';
import '../core/notification_service.dart';

class ManagerControlScreen extends StatefulWidget {
  const ManagerControlScreen({super.key});

  @override
  State<ManagerControlScreen> createState() => _ManagerControlScreenState();
}

class _ManagerControlScreenState extends State<ManagerControlScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  final _matchFormKey = GlobalKey<FormState>();
  final _opponentController = TextEditingController();
  final _venueController = TextEditingController();
  DateTime? _selectedDateTime;

  final _announceFormKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();

  final _teamFormKey = GlobalKey<FormState>();
  final _teamNameController = TextEditingController();
  final _teamGameController = TextEditingController();
  final _teamDescController = TextEditingController();

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _opponentController.dispose();
    _venueController.dispose();
    _titleController.dispose();
    _contentController.dispose();
    _teamNameController.dispose();
    _teamGameController.dispose();
    _teamDescController.dispose();
    super.dispose();
  }

  Future<void> _scheduleMatch() async {
    if (!_matchFormKey.currentState!.validate() || _selectedDateTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all fields and select a date"), backgroundColor: Colors.orange),
      );
      return;
    }
    setState(() => _isLoading = true);

    try {
      final teamId = DemoData.currentPlayerRoster.value?.teamId ?? (DemoData.teams.value.isNotEmpty ? DemoData.teams.value.first.id : '');
      if (SupabaseConfig.useDemoMode.value) {
        DemoData.createMatch(opponentName: _opponentController.text, matchDate: _selectedDateTime!, venue: _venueController.text, teamId: teamId);
      } else {
        await SupabaseConfig.client.from('matches').insert({
          'team_id': teamId,
          'opponent_name': _opponentController.text,
          'match_date': _selectedDateTime!.toIso8601String(),
          'venue': _venueController.text,
          'created_by': DemoData.currentUser.value!.id,
          'status': 'scheduled',
          'result': 'pending',
        });
        await DemoData.syncFromSupabase();
      }
      _opponentController.clear();
      _venueController.clear();
      setState(() => _selectedDateTime = null);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Match Scheduled Successfully!"), backgroundColor: Colors.green));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.redAccent));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _postAnnouncement() async {
    if (!_announceFormKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final teamId = DemoData.currentPlayerRoster.value?.teamId ?? (DemoData.teams.value.isNotEmpty ? DemoData.teams.value.first.id : '');
      if (SupabaseConfig.useDemoMode.value) {
        DemoData.createAnnouncement(title: _titleController.text, content: _contentController.text, teamId: teamId);
      } else {
        await SupabaseConfig.client.from('announcements').insert({
          'team_id': teamId,
          'title': _titleController.text,
          'content': _contentController.text,
          'created_by': DemoData.currentUser.value!.id,
        });
        await DemoData.syncFromSupabase();
      }
      _titleController.clear();
      _contentController.clear();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Announcement Broadcasted!"), backgroundColor: Colors.blueAccent));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.redAccent));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryAccent = isDark ? AppTheme.darkAccentCyan : AppTheme.lightAccentBlue;
    final bgColor = isDark ? AppTheme.darkBg : AppTheme.lightBg;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text("MANAGER CONTROLS", style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 18, letterSpacing: 1.2)),
        elevation: 0,
        backgroundColor: Colors.transparent,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: primaryAccent,
          labelColor: primaryAccent,
          unselectedLabelColor: Colors.grey,
          indicatorWeight: 3,
          labelStyle: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 11),
          tabs: const [
            Tab(text: "MATCHES", icon: Icon(Icons.sports_esports_rounded, size: 20)),
            Tab(text: "BROADCAST", icon: Icon(Icons.campaign_rounded, size: 20)),
            Tab(text: "CLUB", icon: Icon(Icons.settings_suggest_rounded, size: 20)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildMatchTab(primaryAccent, isDark),
          _buildBroadcastTab(isDark),
          _buildSettingsTab(isDark),
        ],
      ),
    );
  }

  Widget _buildMatchTab(Color accent, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Form(
        key: _matchFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader("SCHEDULE NEW FIXTURE", "Organize matches and notify the squad."),
            const SizedBox(height: 28),
            
            GlassInput(
              label: "Opponent Team",
              hint: "e.g. Sentinels, Fnatic",
              prefixIcon: Icons.shield_outlined,
              controller: _opponentController,
              validator: (v) => v!.isEmpty ? "Opponent name is required" : null,
            ),
            const SizedBox(height: 20),
            
            GlassInput(
              label: "Venue / Lobby Details",
              hint: "e.g. VCT Stage 1 / Online EU",
              prefixIcon: Icons.map_outlined,
              controller: _venueController,
              validator: (v) => v!.isEmpty ? "Venue is required" : null,
            ),
            const SizedBox(height: 20),
            
            Text("MATCH DATE & TIME", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: accent, letterSpacing: 1.1)),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () async {
                final d = await showDatePicker(
                  context: context, 
                  initialDate: DateTime.now(), 
                  firstDate: DateTime.now(), 
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                  builder: (context, child) => Theme(data: isDark ? ThemeData.dark() : ThemeData.light(), child: child!),
                );
                if (d != null) {
                  final t = await showTimePicker(context: context, initialTime: TimeOfDay.now());
                  if (t != null) {
                    setState(() => _selectedDateTime = DateTime(d.year, d.month, d.day, t.hour, t.minute));
                  }
                }
              },
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _selectedDateTime != null ? accent.withValues(alpha: 0.5) : Colors.grey.withValues(alpha: 0.2)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _selectedDateTime == null ? "Select Match Timing" : DateFormat('EEEE, d MMM yyyy • HH:mm').format(_selectedDateTime!),
                      style: TextStyle(color: _selectedDateTime == null ? Colors.grey : (isDark ? Colors.white : Colors.black87), fontWeight: _selectedDateTime != null ? FontWeight.bold : FontWeight.normal),
                    ),
                    Icon(Icons.calendar_month_rounded, size: 20, color: accent),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 48),
            NeonButton(
              width: double.infinity,
              text: "Publish Match",
              isLoading: _isLoading,
              onPressed: _scheduleMatch,
              customAccentColor: accent,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBroadcastTab(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Form(
        key: _announceFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader("GLOBAL BROADCAST", "Send instant system alerts to all player devices."),
            const SizedBox(height: 28),
            
            GlassInput(
              label: "Announcement Title",
              hint: "e.g. Training Session Updated",
              prefixIcon: Icons.title_rounded,
              controller: _titleController,
              validator: (v) => v!.isEmpty ? "Title is required" : null,
            ),
            const SizedBox(height: 20),
            
            GlassInput(
              label: "Alert Content",
              hint: "Write your message here...",
              prefixIcon: Icons.chat_bubble_outline_rounded,
              maxLines: 5,
              controller: _contentController,
              validator: (v) => v!.isEmpty ? "Message cannot be empty" : null,
            ),
            
            const SizedBox(height: 48),
            NeonButton(
              width: double.infinity,
              text: "Send Alert Now",
              isLoading: _isLoading,
              customAccentColor: Colors.deepPurpleAccent,
              onPressed: _postAnnouncement,
            ),
            const SizedBox(height: 16),
            NeonButton(
              width: double.infinity,
              text: "Local Diagnostic Test",
              isSecondary: true,
              onPressed: () {
                NotificationService.showNotification(
                  id: 1, 
                  title: "Test Alert", 
                  body: "This is a local system notification test."
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsTab(bool isDark) {
    final accent = isDark ? AppTheme.darkAccentPink : AppTheme.lightAccentPurple;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader("CLUB MANAGEMENT", "Administration and system settings."),
          const SizedBox(height: 28),
          
          Container(
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.05)),
            ),
            child: Column(
              children: [
                _buildModernTile(Icons.verified_user_outlined, "Auto-approve Roster Requests", true),
                _buildModernTile(Icons.visibility_off_outlined, "Hide Team Stats from Public", false),
                _buildModernTile(Icons.analytics_outlined, "Enable Advanced Analytics", true),
                _buildModernTile(Icons.history_toggle_off_rounded, "View Manager Audit Logs", null),
              ],
            ),
          ),
          
          const SizedBox(height: 40),
          _buildSectionHeader("DANGER ZONE", "Irreversible system actions."),
          const SizedBox(height: 16),
          
          NeonButton(
            width: double.infinity,
            text: "Wipe Match History",
            customAccentColor: Colors.redAccent,
            onPressed: () {},
          ),
          const SizedBox(height: 12),
          NeonButton(
            width: double.infinity,
            text: "Reset All Team Data",
            isSecondary: true,
            customAccentColor: Colors.redAccent,
            onPressed: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, String sub) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1.5, color: Colors.grey)),
        const SizedBox(height: 4),
        Text(sub, style: GoogleFonts.inter(fontSize: 13, color: Colors.grey.withValues(alpha: 0.7))),
      ],
    );
  }

  Widget _buildModernTile(IconData icon, String label, bool? toggleValue) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 20, color: Colors.grey),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
          if (toggleValue != null) 
            Switch.adaptive(value: toggleValue, onChanged: (v) {}, activeColor: Colors.blueAccent),
          if (toggleValue == null) 
            const Icon(Icons.chevron_right_rounded, color: Colors.grey),
        ],
      ),
    );
  }
}
