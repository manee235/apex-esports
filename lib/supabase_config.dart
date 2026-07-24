import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  // ====================================================================
  // SUPABASE CREDENTIALS CONFIGURATION
  // Replace these with your project's credentials to connect to Supabase
  // ====================================================================
  static const String supabaseUrl = 'https://lldgmenotcepmdfzgjty.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImxsZGdtZW5vdGNlcG1kZnpnanR5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODI2Mzk1MDgsImV4cCI6MjA5ODIxNTUwOH0.9qqGSCGLuxOFUhtTEVPqbmOY0p_jSPerNVOP7W30yok';

  /// Reactive notifier indicating whether the app is using simulated Demo Mode.
  /// If credentials above are left blank, this defaults to [true].
  static final ValueNotifier<bool> useDemoMode = ValueNotifier<bool>(true);

  /// Initializes the Supabase client. If credentials are empty or the network connection 
  /// fails, it automatically logs a warning and remains in Demo Mode.
  static Future<void> initialize() async {
    if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
      try {
        await Supabase.initialize(
          url: supabaseUrl,
          anonKey: supabaseAnonKey, // ignore: deprecated_member_use
        );
        useDemoMode.value = false;
        debugPrint('Supabase initialized successfully. Live database active.');
      } catch (e) {
        debugPrint('Failed to initialize Supabase: $e. Falling back to Demo Mode.');
        useDemoMode.value = true;
      }
    } else {
      debugPrint('No Supabase credentials config found in supabase_config.dart. App will run in Demo Mode.');
      useDemoMode.value = true;
    }
  }

  /// Returns the current Supabase client instance.
  /// Note: Only call this if [useDemoMode.value] is false.
  static SupabaseClient get client => Supabase.instance.client;
}
