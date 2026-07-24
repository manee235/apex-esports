import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/theme.dart';
import '../core/demo_data.dart';
import '../widgets/glass_widgets.dart';
import '../supabase_config.dart';
import '../models/models.dart';
import 'auth_screen.dart';
import '../core/notification_service.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;

  bool _isLoading = false;
  String? _errorMessage;
  String _selectedAvatar = 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?q=80&w=150&auto=format&fit=crop';

  final List<String> _avatarPresets = [
    'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?q=80&w=150&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1570295999919-56ceb5ecca61?q=80&w=150&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1494790108377-be9c29b29330?q=80&w=150&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?q=80&w=150&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?q=80&w=150&auto=format&fit=crop',
  ];

  @override
  void initState() {
    super.initState();
    final user = DemoData.currentUser.value;
    _nameController = TextEditingController(text: user?.fullName ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    if (user?.avatarUrl != null && user!.avatarUrl!.isNotEmpty) {
      _selectedAvatar = user.avatarUrl!;
    }
  }

  ImageProvider _getAvatarProvider(String url) {
    if (url.startsWith('http')) {
      return NetworkImage(url);
    } else {
      return FileImage(File(url));
    }
  }

  Future<void> _pickCustomAvatar() async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 90,
      );

      if (image == null) return;

      setState(() {
        _selectedAvatar = image.path;
      });
    } catch (e) {
      setState(() => _errorMessage = "Could not access gallery.");
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();

    try {
      String avatarToSave = _selectedAvatar;
      
      // Upload to Storage if it's a local file
      if (!SupabaseConfig.useDemoMode.value && !_selectedAvatar.startsWith('http')) {
        final client = SupabaseConfig.client;
        final userId = client.auth.currentUser!.id;
        final file = File(_selectedAvatar);
        final bytes = await file.readAsBytes();
        final extension = file.path.split('.').last;
        final path = '$userId/avatar_${DateTime.now().millisecondsSinceEpoch}.$extension';

        await client.storage.from('avatars').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: 'image/$extension', upsert: true),
        );
        avatarToSave = client.storage.from('avatars').getPublicUrl(path);
      }

      if (SupabaseConfig.useDemoMode.value) {
        DemoData.completeProfile(fullName: name, phone: phone, avatarUrl: avatarToSave);
      } else {
        final client = SupabaseConfig.client;
        final userId = client.auth.currentUser!.id;

        await client.from('profiles').update({
          'full_name': name,
          'phone': phone,
          'avatar_url': avatarToSave,
          'profile_completed': true,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', userId);

        final res = await client.from('profiles').select().eq('id', userId).single();
        DemoData.currentUser.value = UserProfile.fromJson(res);
      }

      await NotificationService.requestPermissions();

      setState(() => _isLoading = false);
      if (mounted) AuthScreen.resolveNavigation(context);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().contains("403") 
          ? "Permission denied. Please ensure RLS policies are applied." 
          : "Save failed. Check your connection.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryAccent = isDark ? AppTheme.darkAccentCyan : AppTheme.lightAccentBlue;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F121F) : const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, size: 20),
            onPressed: () {
              DemoData.logout();
              Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AuthScreen()));
            },
          )
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Setup Profile",
                  style: GoogleFonts.poppins(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AppTheme.lightTextPrimary,
                  ),
                ),
                Text(
                  "Tell us a bit about yourself to get started.",
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                  ),
                ),
                const SizedBox(height: 40),
                
                // Avatar Section
                Center(
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: _pickCustomAvatar,
                        child: Container(
                          width: 110,
                          height: 110,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: primaryAccent.withValues(alpha: 0.5), width: 2),
                            image: DecorationImage(
                              image: _getAvatarProvider(_selectedAvatar),
                              fit: BoxFit.cover,
                            ),
                          ),
                          child: Align(
                            alignment: Alignment.bottomRight,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(color: primaryAccent, shape: BoxShape.circle),
                              child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 50,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          shrinkWrap: true,
                          itemCount: _avatarPresets.length,
                          itemBuilder: (context, index) {
                            return GestureDetector(
                              onTap: () => setState(() => _selectedAvatar = _avatarPresets[index]),
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 6),
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: _selectedAvatar == _avatarPresets[index] ? primaryAccent : Colors.transparent,
                                    width: 2,
                                  ),
                                  image: DecorationImage(
                                    image: NetworkImage(_avatarPresets[index]),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 40),

                GlassInput(
                  label: "Full Name",
                  hint: "John Doe",
                  controller: _nameController,
                  prefixIcon: Icons.person_outline,
                  validator: (v) => v!.isEmpty ? "Name is required" : null,
                ),
                const SizedBox(height: 24),
                GlassInput(
                  label: "Phone",
                  hint: "+1234567890",
                  controller: _phoneController,
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: (v) => v!.isEmpty ? "Phone is required" : null,
                ),
                
                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                    ),
                  ),
                  
                const SizedBox(height: 48),
                NeonButton(
                  width: double.infinity,
                  text: "Complete Setup",
                  isLoading: _isLoading,
                  onPressed: _saveProfile,
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
