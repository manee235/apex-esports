import 'package:flutter/material.dart';
import 'supabase_config.dart';
import 'core/theme.dart';
import 'core/demo_data.dart';
import 'models/models.dart';
import 'screens/auth_screen.dart';
import 'core/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Notification Service
  await NotificationService.initialize();
  
  // Request notification permissions for first-time use
  await NotificationService.requestPermissions();
  
  // Initialize Supabase (with Demo mode fallbacks)
  await SupabaseConfig.initialize();
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.themeMode,
      builder: (context, currentThemeMode, _) {
        return MaterialApp(
          title: 'Apex Esports Club',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: currentThemeMode,
          home: const InitializerScreen(),
        );
      },
    );
  }
}

class InitializerScreen extends StatefulWidget {
  const InitializerScreen({super.key});

  @override
  State<InitializerScreen> createState() => _InitializerScreenState();
}

class _InitializerScreenState extends State<InitializerScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuthentication();
  }

  Future<void> _checkAuthentication() async {
    // Wait for splash screen visibility
    await Future.delayed(const Duration(milliseconds: 2000));

    try {
      if (!SupabaseConfig.useDemoMode.value) {
        final client = SupabaseConfig.client;
        final session = client.auth.currentSession;
        
        if (session != null && session.user != null) {
          DemoData.clearMockData();
          await DemoData.syncFromSupabase();
          
          // Fetch profile details
          final res = await client.from('profiles').select().eq('id', session.user!.id).single();
          final profile = UserProfile.fromJson(res as Map<String, dynamic>);
          DemoData.currentUser.value = profile;

          if (profile.role == 'player') {
            // Load player roster row if exists
            final rosterRes = await client.from('players').select().eq('profile_id', profile.id).maybeSingle();
            if (rosterRes != null) {
              DemoData.currentPlayerRoster.value = Player.fromJson(rosterRes as Map<String, dynamic>, userProfile: profile);
            } else {
              DemoData.currentPlayerRoster.value = null;
            }
          }
          
          if (mounted) {
            AuthScreen.resolveNavigation(context);
          }
          return;
        }
      }
    } catch (e) {
      debugPrint("Startup authentication query failed: $e. Going to login.");
    }

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AuthScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'logo.png',
              width: 180,
              height: 180,
            ),
            const SizedBox(height: 40),
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.blueAccent),
              strokeWidth: 2,
            ),
          ],
        ),
      ),
    );
  }
}
