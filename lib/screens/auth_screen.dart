import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import '../supabase_config.dart';
import '../core/theme.dart';
import '../core/demo_data.dart';
import '../models/models.dart';
import '../widgets/glass_widgets.dart';
import 'profile_setup_screen.dart';
import 'join_request_screen.dart';
import 'pending_approval_screen.dart';
import 'dashboard_shell.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();

  static void resolveNavigation(BuildContext context) {
    final user = DemoData.currentUser.value;
    if (user == null) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AuthScreen()));
      return;
    }

    if (!user.profileCompleted) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const ProfileSetupScreen()));
      return;
    }

    if (user.role == 'manager') {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const DashboardShell()));
      return;
    }

    final roster = DemoData.currentPlayerRoster.value;
    if (roster == null) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const JoinRequestScreen()));
      return;
    }

    if (roster.status == 'pending') {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const PendingApprovalScreen()));
      return;
    }

    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const DashboardShell()));
  }
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  bool _isSignUp = false;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleAuth() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (SupabaseConfig.useDemoMode.value) {
        DemoData.attemptLogin(_emailController.text, _passwordController.text);
        if (_isSignUp) DemoData.completeProfile(fullName: _nameController.text, phone: _phoneController.text);
      } else {
        final client = SupabaseConfig.client;
        if (_isSignUp) {
          final res = await client.auth.signUp(
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
            data: {'full_name': _nameController.text.trim(), 'phone': _phoneController.text.trim()},
          );
          if (res.user == null) throw Exception("Signup failed");
        } else {
          await client.auth.signInWithPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
          );
        }
        await DemoData.syncFromSupabase();
        
        final profileRes = await client.from('profiles').select().eq('id', client.auth.currentUser!.id).single();
        DemoData.currentUser.value = UserProfile.fromJson(profileRes);
      }

      setState(() => _isLoading = false);
      if (mounted) AuthScreen.resolveNavigation(context);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().contains("Invalid login") ? "Invalid email or password" : "Authentication failed";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryAccent = isDark ? AppTheme.darkAccentCyan : AppTheme.lightAccentBlue;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F121F) : const Color(0xFFF9FAFB),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Image.asset(
                      'logo.png',
                      width: 120,
                      height: 120,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: primaryAccent.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.sports_esports, color: primaryAccent, size: 32),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    _isSignUp ? "Create Account" : "Welcome Back",
                    style: GoogleFonts.poppins(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : AppTheme.lightTextPrimary,
                    ),
                  ),
                  Text(
                    _isSignUp ? "Join the Apex Esports community today." : "Sign in to manage your club and matches.",
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 40),
                  
                  if (_isSignUp) ...[
                    GlassInput(
                      label: "Full Name",
                      hint: "Marcus Vance",
                      controller: _nameController,
                      prefixIcon: Icons.person_outline,
                      validator: (v) => v!.isEmpty ? "Required" : null,
                    ),
                    const SizedBox(height: 20),
                  ],
                  
                  GlassInput(
                    label: "Email",
                    hint: "player@apexesports.com",
                    controller: _emailController,
                    prefixIcon: Icons.mail_outline,
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) => v!.isEmpty ? "Required" : null,
                  ),
                  const SizedBox(height: 20),
                  
                  GlassInput(
                    label: "Password",
                    hint: "••••••••",
                    controller: _passwordController,
                    prefixIcon: Icons.lock_outline,
                    isPassword: true,
                    validator: (v) => v!.length < 6 ? "Min 6 characters" : null,
                  ),
                  
                  if (_errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(_errorMessage!, style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
                    ),
                    
                  const SizedBox(height: 40),
                  NeonButton(
                    width: double.infinity,
                    text: _isSignUp ? "Sign Up" : "Sign In",
                    isLoading: _isLoading,
                    onPressed: _handleAuth,
                  ),
                  const SizedBox(height: 24),
                  
                  Center(
                    child: TextButton(
                      onPressed: () => setState(() { _isSignUp = !_isSignUp; _errorMessage = null; }),
                      child: Text(
                        _isSignUp ? "Already have an account? Sign In" : "New to Apex? Create an account",
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: primaryAccent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
