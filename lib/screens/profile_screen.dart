import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../core/demo_data.dart';
import '../supabase_config.dart';
import '../models/models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_screen.dart';
import '../core/theme.dart';
import '../widgets/glass_widgets.dart';
import '../core/notification_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isUploading = false;

  ImageProvider _getAvatarProvider(String url) {
    final cleanUrl = url.trim();
    if (cleanUrl.isEmpty) {
      return const NetworkImage('https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?q=80&w=300&auto=format&fit=crop');
    }
    if (cleanUrl.startsWith('http://') || cleanUrl.startsWith('https://')) {
      return NetworkImage(cleanUrl);
    }
    try {
      return FileImage(File(cleanUrl));
    } catch (_) {
      return const NetworkImage('https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?q=80&w=300&auto=format&fit=crop');
    }
  }

  Future<void> _updateAvatarPhoto() async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 500, maxHeight: 500, imageQuality: 85);
      if (image == null) return;

      setState(() => _isUploading = true);

      String newUrl = '';
      if (SupabaseConfig.useDemoMode.value) {
        newUrl = image.path;
        DemoData.currentUser.value =
            DemoData.currentUser.value?.copyWith(avatarUrl: newUrl);
      } else {
        final client = SupabaseConfig.client;
        final userId = client.auth.currentUser!.id;
        final bytes = await image.readAsBytes();
        final path =
            '$userId/avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
        await client.storage.from('avatars').uploadBinary(path, bytes,
            fileOptions:
                const FileOptions(contentType: 'image/jpeg', upsert: true));
        newUrl = client.storage.from('avatars').getPublicUrl(path);
        await client.from('profiles').update({
          'avatar_url': newUrl,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', userId);
        final res = await client
            .from('profiles')
            .select()
            .eq('id', userId)
            .single();
        DemoData.currentUser.value = UserProfile.fromJson(res);
      }

      if (mounted) {
        NotificationService.showNotification(
          id: 1,
          title: "Profile Updated",
          body: "Your avatar photo has been updated successfully.",
        );
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Photo updated successfully!'),
            backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Upload failed: $e'), backgroundColor: Colors.redAccent));
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _showEditProfile() {
    final user = DemoData.currentUser.value;
    final roster = DemoData.currentPlayerRoster.value;
    if (user == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => EditProfileSheet(userProfile: user, playerRoster: roster),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = DemoData.currentUser.value;
    final roster = DemoData.currentPlayerRoster.value;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bg = isDark ? const Color(0xFF12131A) : const Color(0xFFF4F7FC);
    final cardBg = isDark ? const Color(0xFF1D1F2A) : Colors.white;
    final cardBorder = isDark
        ? Colors.white.withValues(alpha: 0.05)
        : Colors.black.withValues(alpha: 0.06);
    final textPrimary = isDark ? Colors.white : const Color(0xFF1E202C);
    final textSec = isDark
        ? Colors.white.withValues(alpha: 0.40)
        : const Color(0xFF6C727F);
    
    final accentBlue = const Color(0xFF2D8CFF);
    final accentGreen = const Color(0xFF4BD37B);

    final activeTeam = roster != null && DemoData.teams.value.isNotEmpty
        ? DemoData.teams.value.firstWhere(
            (t) => t.id == roster.teamId,
            orElse: () => DemoData.teams.value.first,
          )
        : null;

    final name = user?.fullName ?? 'Player Name';
    final email = user?.email ?? 'player@apexesports.com';
    final phone = user?.phone ?? '+94 77 123 4567';
    final role = roster?.gameRole ?? 'Free Agent';
    final jersey = (roster != null && roster.jerseyNumber != null) ? '#${roster.jerseyNumber}' : '—';
    final teamName = activeTeam?.name ?? 'Free Agent';
    final gameTitle = activeTeam?.gameTitle ?? '—';
    final status = roster != null ? roster.status.toUpperCase() : 'ACTIVE';
    final avatarUrl = user?.avatarUrl ?? '';

    final upcomingMatches = DemoData.matches.value.take(2).toList();

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: cardBorder),
                      ),
                      child: Icon(Icons.arrow_back_ios_new_rounded,
                          color: textPrimary, size: 16),
                    ),
                  ),
                  Text(
                    'My Profile',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      DemoData.logout();
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const AuthScreen()),
                        (_) => false,
                      );
                    },
                    child: Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.red.withValues(alpha: 0.15)),
                      ),
                      child: const Icon(Icons.logout_rounded,
                          color: Colors.redAccent, size: 18),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: cardBorder),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 15, offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: 0, right: 0,
                      child: GestureDetector(
                        onTap: _showEditProfile,
                        child: Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                            color: accentBlue,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: accentBlue.withValues(alpha: 0.35),
                                blurRadius: 8, offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.edit_rounded,
                              color: Colors.white, size: 16),
                        ),
                      ),
                    ),

                    Column(
                      children: [
                        Center(
                          child: GestureDetector(
                            onTap: _updateAvatarPhoto,
                            child: Stack(
                              children: [
                                CircleAvatar(
                                  radius: 46,
                                  backgroundImage: _getAvatarProvider(avatarUrl),
                                  backgroundColor: accentBlue.withValues(alpha: 0.1),
                                ),
                                if (_isUploading)
                                  const Positioned.fill(
                                    child: CircularProgressIndicator(color: Colors.white),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        Text(
                          name,
                          style: GoogleFonts.poppins(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),

                        Text(
                          email,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: textSec,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 18),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: accentBlue.withValues(alpha: 0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.videocam_rounded,
                                      size: 15, color: accentBlue),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  roster?.inGameName ?? 'no_ign',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: accentGreen.withValues(alpha: 0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.phone_rounded,
                                      size: 15, color: accentGreen),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  phone,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: cardBorder),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _GridItem(value: teamName.split(' ').first, label: 'Current Team', textPrimary: textPrimary, textSec: textSec),
                        _GridItem(value: role, label: 'Game Role', textPrimary: textPrimary, textSec: textSec),
                        _GridItem(value: jersey, label: 'Jersey No.', textPrimary: textPrimary, textSec: textSec),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Divider(color: Colors.transparent, height: 1),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _GridItem(value: gameTitle == '—' ? 'Apex' : gameTitle.split(' ').first, label: 'Main Game', textPrimary: textPrimary, textSec: textSec),
                        _GridItem(value: upcomingMatches.length.toString(), label: 'Matches Set', textPrimary: textPrimary, textSec: textSec),
                        _GridItem(value: status, label: 'Player Status', textPrimary: textPrimary, textSec: textSec, isGreen: true),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'CURRENT MATCH SCHEDULE',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                      color: textSec,
                    ),
                  ),
                  Text(
                    upcomingMatches.length.toString(),
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (upcomingMatches.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: cardBorder),
                  ),
                  child: Center(
                    child: Text(
                      'No matches scheduled.',
                      style: GoogleFonts.poppins(fontSize: 13, color: textSec),
                    ),
                  ),
                )
              else
                ...upcomingMatches.map((match) {
                  final date = match.matchDate;
                  final dateStr = '${date.day}/${date.month} @ ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: cardBorder),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'vs ${match.opponentName}',
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              match.venue ?? 'Apex Arena',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: textSec,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: accentBlue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            dateStr,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: accentBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _GridItem extends StatelessWidget {
  final String value;
  final String label;
  final Color textPrimary;
  final Color textSec;
  final bool isGreen;

  const _GridItem({
    required this.value,
    required this.label,
    required this.textPrimary,
    required this.textSec,
    this.isGreen = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: isGreen ? const Color(0xFF4BD37B) : textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: textSec,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class EditProfileSheet extends StatefulWidget {
  final UserProfile userProfile;
  final Player? playerRoster;

  const EditProfileSheet({
    super.key,
    required this.userProfile,
    this.playerRoster,
  });

  @override
  State<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _ignController;
  late TextEditingController _roleController;
  late TextEditingController _jerseyController;

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.userProfile.fullName);
    _phoneController = TextEditingController(text: widget.userProfile.phone);
    _ignController = TextEditingController(text: widget.playerRoster?.inGameName ?? '');
    _roleController = TextEditingController(text: widget.playerRoster?.gameRole ?? '');
    _jerseyController = TextEditingController(text: widget.playerRoster?.jerseyNumber?.toString() ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _ignController.dispose();
    _roleController.dispose();
    _jerseyController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final ign = widget.playerRoster != null ? _ignController.text.trim() : null;
    final role = widget.playerRoster != null ? _roleController.text.trim() : null;
    final jerseyStr = widget.playerRoster != null ? _jerseyController.text.trim() : null;

    int? jerseyNum;
    if (jerseyStr != null && jerseyStr.isNotEmpty) {
      jerseyNum = int.parse(jerseyStr);
    }

    try {
      await DemoData.updateProfileAndRoster(
        fullName: name,
        phone: phone,
        inGameName: ign,
        gameRole: role,
        jerseyNumber: jerseyNum,
      );
      if (mounted) {
        Navigator.pop(context);
        NotificationService.showNotification(
          id: 2,
          title: "Profile Updated",
          body: "Your profile details have been saved successfully.",
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Profile updated successfully!"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryAccent = isDark ? AppTheme.darkAccentCyan : AppTheme.lightAccentBlue;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.transparent,
        ),
        child: GlassCard(
          blur: 24,
          borderRadius: 24,
          padding: const EdgeInsets.all(24.0),
          margin: const EdgeInsets.only(top: 80),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                  
                  Text(
                    "EDIT PROFILE",
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF1E202C),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Update your personal details below.",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: isDark ? Colors.white.withValues(alpha: 0.5) : const Color(0xFF6C727F),
                    ),
                  ),
                  const SizedBox(height: 24),

                  GlassInput(
                    label: "Full Name",
                    hint: "e.g. Marcus Vance",
                    controller: _nameController,
                    prefixIcon: Icons.person_outline_rounded,
                    validator: (v) => (v == null || v.trim().isEmpty) ? "Name is required" : null,
                  ),
                  const SizedBox(height: 16),

                  GlassInput(
                    label: "Phone Number",
                    hint: "e.g. +94771234567",
                    controller: _phoneController,
                    prefixIcon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    validator: (v) => (v == null || v.trim().isEmpty) ? "Phone number is required" : null,
                  ),

                  if (widget.playerRoster != null) ...[
                    const SizedBox(height: 16),
                    GlassInput(
                      label: "In-Game Name (IGN)",
                      hint: "e.g. Viper-Marcus",
                      controller: _ignController,
                      prefixIcon: Icons.videogame_asset_outlined,
                      validator: (v) => (v == null || v.trim().isEmpty) ? "IGN is required" : null,
                    ),
                    const SizedBox(height: 16),
                    GlassInput(
                      label: "Game Role",
                      hint: "e.g. Duelist / IGL",
                      controller: _roleController,
                      prefixIcon: Icons.military_tech_outlined,
                    ),
                    const SizedBox(height: 16),
                    GlassInput(
                      label: "Jersey Number",
                      hint: "e.g. 7",
                      controller: _jerseyController,
                      prefixIcon: Icons.tag_rounded,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        if (v != null && v.isNotEmpty) {
                          final val = int.tryParse(v);
                          if (val == null) return "Must be a valid integer";
                          if (val < 0 || val > 999) return "Must be between 0 and 999";
                        }
                        return null;
                      },
                    ),
                  ],

                  if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                    ),
                  ],

                  const SizedBox(height: 32),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.1)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: Text(
                            "CANCEL",
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: NeonButton(
                          text: "SAVE CHANGES",
                          isLoading: _isLoading,
                          onPressed: _save,
                          customAccentColor: primaryAccent,
                          height: 48,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
