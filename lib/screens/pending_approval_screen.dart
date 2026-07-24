import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme.dart';
import '../core/demo_data.dart';
import '../widgets/glass_widgets.dart';
import '../supabase_config.dart';
import '../models/models.dart';
import 'auth_screen.dart';

class PendingApprovalScreen extends StatefulWidget {
  const PendingApprovalScreen({super.key});

  @override
  State<PendingApprovalScreen> createState() => _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends State<PendingApprovalScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  bool _isChecking = false;
  bool _isCancelling = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _checkStatus() async {
    setState(() {
      _isChecking = true;
      _errorMessage = null;
    });

    try {
      if (SupabaseConfig.useDemoMode.value) {
        await Future.delayed(const Duration(milliseconds: 1200));
        final userId = DemoData.currentUser.value!.id;
        final rosterMatch = DemoData.players.value.where((p) => p.profileId == userId);
        if (rosterMatch.isNotEmpty) {
          DemoData.currentPlayerRoster.value = rosterMatch.first;
        } else {
          DemoData.currentPlayerRoster.value = null;
        }
      } else {
        final client = SupabaseConfig.client;
        final userId = DemoData.currentUser.value!.id;
        
        final rosterRes = await client.from('players').select().eq('profile_id', userId).maybeSingle();
        if (rosterRes != null) {
          DemoData.currentPlayerRoster.value = Player.fromJson(rosterRes as Map<String, dynamic>, userProfile: DemoData.currentUser.value);
        } else {
          DemoData.currentPlayerRoster.value = null;
        }
      }

      setState(() => _isChecking = false);
      if (mounted) AuthScreen.resolveNavigation(context);
    } catch (e) {
      setState(() {
        _isChecking = false;
        _errorMessage = "Unable to reach server. Please try again.";
      });
    }
  }

  Future<void> _cancelRequest() async {
    final roster = DemoData.currentPlayerRoster.value;
    if (roster == null) return;

    setState(() {
      _isCancelling = true;
      _errorMessage = null;
    });

    try {
      if (SupabaseConfig.useDemoMode.value) {
        DemoData.rejectJoinRequest(roster.id);
        setState(() => _isCancelling = false);
        AuthScreen.resolveNavigation(context);
      } else {
        final client = SupabaseConfig.client;
        await client.from('players').delete().eq('id', roster.id);
        DemoData.currentPlayerRoster.value = null;
        
        setState(() => _isCancelling = false);
        AuthScreen.resolveNavigation(context);
      }
    } catch (e) {
      setState(() {
        _isCancelling = false;
        _errorMessage = "Cancellation failed: ${e.toString()}";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryAccent = isDark ? AppTheme.darkAccentCyan : AppTheme.lightAccentBlue;
    final roster = DemoData.currentPlayerRoster.value;
    
    final requestedTeamName = DemoData.teams.value.firstWhere(
      (t) => t.id == roster?.teamId,
      orElse: () => Team(
        id: '',
        name: 'Apex Esports Team',
        gameTitle: 'Esports',
        managerId: '',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    ).name;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F121F) : const Color(0xFFF9FAFB),
      body: Stack(
        children: [
          // Minimalist Abstract Background
          if (isDark)
            Positioned(
              top: -150,
              left: -100,
              child: Container(
                width: 400,
                height: 400,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      primaryAccent.withValues(alpha: 0.08),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28.0),
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  
                  // Status Animation
                  Center(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        RotationTransition(
                          turns: _animationController,
                          child: Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: primaryAccent.withValues(alpha: 0.1),
                                width: 1,
                              ),
                            ),
                          ),
                        ),
                        Container(
                          width: 70,
                          height: 70,
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.hourglass_bottom_rounded,
                            color: Colors.amber,
                            size: 32,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 32),
                  
                  Text(
                    "Application Pending",
                    style: GoogleFonts.poppins(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      color: isDark ? Colors.white : AppTheme.lightTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      "Your request to join $requestedTeamName is currently under review.",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                        height: 1.5,
                      ),
                    ),
                  ),
                  
                  const Spacer(),
                  
                  // Clean Info Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.05),
                      ),
                      boxShadow: isDark ? [] : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        )
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildDetailRow("Team", requestedTeamName, isDark),
                        const SizedBox(height: 16),
                        _buildDetailRow("In-Game Name", roster?.inGameName ?? 'N/A', isDark),
                        const SizedBox(height: 16),
                        _buildDetailRow("Role", roster?.gameRole ?? 'N/A', isDark),
                        const SizedBox(height: 16),
                        _buildDetailRow("Jersey Number", roster?.jerseyNumber?.toString() ?? 'N/A', isDark, isLast: true),
                      ],
                    ),
                  ),
                  
                  const Spacer(),
                  
                  if (_errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                      ),
                    ),

                  NeonButton(
                    width: double.infinity,
                    text: "Refresh Status",
                    isLoading: _isChecking,
                    onPressed: _checkStatus,
                  ),
                  const SizedBox(height: 16),
                  
                  GestureDetector(
                    onTap: _isCancelling ? null : _cancelRequest,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: _isCancelling 
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.grey))
                        : Text(
                            "Withdraw Application",
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.redAccent.withValues(alpha: 0.8),
                            ),
                          ),
                    ),
                  ),
                  
                  const Spacer(),
                  
                  // Minimal logout
                  TextButton(
                    onPressed: () {
                      DemoData.logout();
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(builder: (_) => const AuthScreen()),
                      );
                    },
                    child: Text(
                      "Sign Out",
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: isDark ? AppTheme.darkTextSecondary.withValues(alpha: 0.5) : AppTheme.lightTextSecondary.withValues(alpha: 0.5),
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, bool isDark, {bool isLast = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: isDark ? AppTheme.darkTextSecondary.withValues(alpha: 0.5) : AppTheme.lightTextSecondary.withValues(alpha: 0.5),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white.withValues(alpha: 0.9) : AppTheme.lightTextPrimary,
          ),
        ),
      ],
    );
  }
}
