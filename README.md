# 🎮 Apex Esports — Flutter App

A full-featured **esports club management application** built in Flutter, supporting both live Supabase backend and an offline **Demo Mode**. It serves two user roles — **Managers** and **Players** — with a rich glassmorphism UI, real-time notifications, team roster control, match scheduling, in-app chat, and broadcast announcements.

---

## 📋 Table of Contents

1. [Tech Stack](#-tech-stack)
2. [Dependencies](#-dependencies)
3. [Project Structure](#-project-structure)
4. [Data Models](#-data-models)
5. [Code Segments](#-code-segments)
   - [App Entry Point & Initialization](#1-app-entry-point--initialization)
   - [Supabase Configuration](#2-supabase-configuration)
   - [Demo Data Layer](#3-demo-data-layer)
   - [Authentication](#4-authentication)
   - [Navigation & Dashboard Shell](#5-navigation--dashboard-shell)
   - [Home Screen & Role-based UI](#6-home-screen--role-based-ui)
   - [Broadcasts & Announcements](#7-broadcasts--announcements)
   - [Real-time Listeners](#8-real-time-listeners)
   - [Push Notifications](#9-push-notifications)
   - [Profile Screen & Edit Sheet](#10-profile-screen--edit-sheet)
   - [Roster Management](#11-roster-management)
   - [Match Scheduling](#12-match-scheduling)
   - [Attendance Tracking](#13-attendance-tracking)
   - [Join Request Flow](#14-join-request-flow)
   - [Chat System](#15-chat-system)
   - [Glass UI Widgets](#16-glass-ui-widgets)
6. [Demo Mode vs Live Mode](#-demo-mode-vs-live-mode)
7. [Running the App](#-running-the-app)

---

## 🛠 Tech Stack

| Layer | Technology |
|-------|-----------|
| **Framework** | Flutter (Dart) — SDK `^3.11.5` |
| **Backend / Database** | Supabase (PostgreSQL + Realtime) |
| **Authentication** | Supabase Auth (Email/Password) |
| **State Management** | `ValueNotifier` (reactive, no third-party state lib) |
| **Local Notifications** | `flutter_local_notifications` |
| **Permissions** | `permission_handler` |
| **Typography** | Google Fonts (Poppins, Inter) |
| **Formatting** | `intl` package (DateTime formatting) |
| **Photo Picking** | `image_picker` |
| **ID Generation** | `uuid` (v4 UUIDs for demo entries) |
| **Loading Skeletons** | `shimmer` |

---

## 📦 Dependencies

All dependencies are declared in `pubspec.yaml`:

### Runtime Dependencies

```yaml
dependencies:
  flutter:
    sdk: flutter
  supabase_flutter: ^2.6.0    # Backend, auth, database, realtime
  google_fonts: ^6.1.0        # Poppins & Inter typography
  intl: ^0.19.0               # DateTime formatting (DateFormat)
  shimmer: ^3.0.0             # Shimmer loading skeleton effects
  uuid: ^4.3.3                # UUID v4 generation for demo IDs
  permission_handler: ^11.3.1 # OS-level permission requests (notifications)
  image_picker: ^1.2.2        # Pick photos from gallery or camera
  flutter_local_notifications: ^17.2.3  # Local push notifications
  cupertino_icons: ^1.0.8     # iOS-style icon assets
```

### Dev Dependencies

```yaml
dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0           # Code quality rules
  flutter_launcher_icons: ^0.13.1 # Auto-generates app icon from logo.png
```

### What Each Dependency Does

| Package | Role in App |
|---------|-------------|
| `supabase_flutter` | Powers the live backend — authenticates users, reads/writes PostgreSQL tables (`profiles`, `teams`, `players`, `matches`, `announcements`), and subscribes to real-time changes via Supabase Realtime. |
| `google_fonts` | Loads **Poppins** (headers, bold labels) and **Inter** (subtext, numeric stats) directly from the Google Fonts CDN without bundling `.ttf` files. |
| `intl` | Used with `DateFormat` in HomeScreen and MatchesScreen to format timestamps like `EEE, d MMM · h:mm a`. |
| `flutter_local_notifications` | Sends device-level push notifications via the `NotificationService` singleton. Used when a profile is saved, avatar is updated, or join request status changes. |
| `permission_handler` | Requests OS notification permission on Android 13+ using `Permission.notification.request()`. |
| `image_picker` | Invoked in `ProfileScreen._updateAvatarPhoto()` to open the native gallery picker and return a selected image file path. |
| `uuid` | Generates unique `v4` UUIDs for demo-mode objects (teams, players, matches) so they do not collide. |
| `shimmer` | Provides the pulsing shimmer animation over placeholder containers while Supabase data loads. |

---

## 📁 Project Structure

```
lib/
├── main.dart                     # App entry point, theme setup
├── supabase_config.dart          # Supabase credentials & init
│
├── core/
│   ├── demo_data.dart            # Global state (ValueNotifier) + mock data
│   ├── notification_service.dart # Local notification wrapper
│   └── theme.dart                # AppTheme colors & dark/light tokens
│
├── models/
│   └── models.dart               # All data models (UserProfile, Team, Player,
│                                 #   EsportsMatch, Attendance, Announcement,
│                                 #   ChatMessage, ChatConversation)
│
├── screens/
│   ├── auth_screen.dart          # Login / Sign-up screen
│   ├── profile_setup_screen.dart # First-time onboarding
│   ├── dashboard_shell.dart      # Bottom nav host with realtime listeners
│   ├── home_screen.dart          # Analytics dashboard (role-based)
│   ├── profile_screen.dart       # User profile + edit sheet
│   ├── roster_screen.dart        # Team roster management
│   ├── matches_screen.dart       # Match scheduling and results
│   ├── attendance_screen.dart    # Per-match attendance marking
│   ├── manager_control_screen.dart # Announcements & club settings
│   ├── join_request_screen.dart  # Player team join flow
│   ├── pending_approval_screen.dart # Waiting for manager approval
│   ├── chat_list_screen.dart     # Conversation list
│   └── chat_room_screen.dart     # In-chat messaging screen
│
└── widgets/
    └── glass_widgets.dart        # GlassCard, GlassInput, NeonButton, etc.
```

---

## 🗂 Data Models

All Dart models live in `lib/models/models.dart`. Each has `fromJson`, `toJson`, and `copyWith` factory methods for Supabase and state update compatibility.

### UserProfile
Represents an authenticated user (player or manager).

```dart
class UserProfile {
  final String id;          // Supabase auth user ID
  final String fullName;
  final String email;
  final String phone;
  final String role;        // 'player' | 'manager'
  final String? avatarUrl;
  final bool profileCompleted;
  final DateTime createdAt, updatedAt;
}
```

### Team
A gaming club with a game title and an owning manager.

```dart
class Team {
  final String id, name, gameTitle, managerId;
  final String? description, logoUrl;
}
```

### Player
A roster entry linking a `UserProfile` to a `Team`.

```dart
class Player {
  final String id, profileId, teamId, inGameName;
  final String? gameRole;
  final int? jerseyNumber;
  final String status;      // 'pending' | 'active' | 'benched' | 'removed'
  final UserProfile? profile; // Optional nested profile
}
```

### EsportsMatch
A scheduled competitive match for a team.

```dart
class EsportsMatch {
  final String id, teamId, opponentName, status, result;
  final DateTime matchDate;
  final String? venue, scoreSummary;
}
```

### Announcement
A broadcast message from a manager to their team.

```dart
class Announcement {
  final String id, teamId, title, content, createdBy;
}
```

### Attendance
Tracks each player's presence at a given match.

```dart
class Attendance {
  final String id, matchId, playerId;
  final String status; // 'present' | 'absent' | 'late' | 'excused'
  final String? notes, markedBy;
}
```

### ChatMessage / ChatConversation
Models for the in-app messaging system.

```dart
class ChatMessage {
  final String id, conversationId, senderId, senderName, content;
  final String type;   // 'text' | 'image'
  final bool isDeleted;
}

class ChatConversation {
  final String id, type;  // 'direct' | 'group'
  String displayName(String currentUserId) { ... }
}
```

---

## 🔍 Code Segments

### 1. App Entry Point & Initialization

**File:** `lib/main.dart`

The `main()` function initializes services before launching the Flutter app:

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.initialize();       // Connect to Supabase or Demo Mode
  await NotificationService.initialize();  // Set up notification channels
  DemoData.initializeDemoData();           // Seed mock data if in Demo Mode
  runApp(const ApexEsportsApp());
}
```

The root `ApexEsportsApp` widget sets up the `MaterialApp` with dark/light theme using `AppTheme` tokens.

---

### 2. Supabase Configuration

**File:** `lib/supabase_config.dart`

A static class that centralizes all backend connection logic.

```dart
class SupabaseConfig {
  static const String supabaseUrl = 'https://your-project.supabase.co';
  static const String supabaseAnonKey = 'your-anon-key';

  // Reactive toggle — true = mock local data, false = live Supabase
  static final ValueNotifier<bool> useDemoMode = ValueNotifier<bool>(true);

  static Future<void> initialize() async {
    if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
      try {
        await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
        useDemoMode.value = false;  // Connected — use live data
      } catch (e) {
        useDemoMode.value = true;   // Failed — fall back to Demo Mode
      }
    }
  }

  static SupabaseClient get client => Supabase.instance.client;
}
```

To connect your own Supabase project, replace `supabaseUrl` and `supabaseAnonKey` with your credentials from the Supabase Dashboard (Project Settings → API).

---

### 3. Demo Data Layer

**File:** `lib/core/demo_data.dart`

`DemoData` is the heart of the app's offline-first approach. It holds all application state as **static `ValueNotifier` instances**, making the entire UI reactive without a third-party state management library.

```dart
class DemoData {
  // Global reactive state
  static final ValueNotifier<List<Team>> teams = ValueNotifier([]);
  static final ValueNotifier<List<Player>> players = ValueNotifier([]);
  static final ValueNotifier<List<EsportsMatch>> matches = ValueNotifier([]);
  static final ValueNotifier<List<Announcement>> announcements = ValueNotifier([]);
  static final ValueNotifier<UserProfile?> currentUser = ValueNotifier(null);
  static final ValueNotifier<Player?> currentPlayerRoster = ValueNotifier(null);

  // Demo mode login simulator
  static void attemptLogin(String email, String password) { ... }

  // Sync live data from Supabase
  static Future<void> syncFromSupabase() async { ... }

  // Clear all state on logout
  static void clearMockData() { ... }
}
```

Any widget wrapped in a `ValueListenableBuilder` automatically rebuilds when the corresponding notifier updates.

---

### 4. Authentication

**File:** `lib/screens/auth_screen.dart`

Handles both **Sign In** and **Sign Up** in a single screen with a toggle.

```dart
Future<void> _handleAuth() async {
  if (SupabaseConfig.useDemoMode.value) {
    // Demo mode: simulates login with mock profiles
    DemoData.attemptLogin(email, password);
  } else {
    // Live mode: delegates to Supabase Auth
    if (_isSignUp) {
      await client.auth.signUp(email: email, password: password, data: {...});
    } else {
      await client.auth.signInWithPassword(email: email, password: password);
    }
    await DemoData.syncFromSupabase();
    DemoData.currentUser.value = UserProfile.fromJson(profileRes);
  }

  // Smart navigation based on user state
  AuthScreen.resolveNavigation(context);
}
```

#### Navigation Resolution

After login, `resolveNavigation()` applies a decision tree to redirect correctly:

```
user == null               → AuthScreen            (Not logged in)
!user.profileCompleted     → ProfileSetupScreen    (New user onboarding)
user.role == 'manager'     → DashboardShell        (Manager dashboard)
roster == null             → JoinRequestScreen     (No team yet)
roster.status == 'pending' → PendingApprovalScreen (Awaiting approval)
else                       → DashboardShell        (Active player)
```

---

### 5. Navigation & Dashboard Shell

**File:** `lib/screens/dashboard_shell.dart`

The `DashboardShell` hosts the bottom navigation bar and swaps between screens. It also initialises **Supabase Realtime listeners** on load.

```dart
@override
void initState() {
  super.initState();
  _requestNotificationPermission();
  _setupRealtimeListeners();
  DemoData.currentPlayerRoster.addListener(_setupRealtimeListeners);
  DemoData.teams.addListener(_setupRealtimeListeners);
}
```

Bottom navigation items are **role-aware**:
- **Players:** Home · Matches · Roster · Attendance · Chat · Profile
- **Managers:** Home · Matches · Roster · Attendance · Control Panel · Chat

---

### 6. Home Screen & Role-based UI

**File:** `lib/screens/home_screen.dart`

The home screen renders completely different widgets based on `user.role`:

```dart
if (user.role == 'manager')
  _buildManagerAnalytics(...)   // Club-wide stats: total players, W/L, KD
else
  _buildPlayerDashboard(...)    // Personal stats: role, team, match countdown
```

Features a **live countdown timer** to the next match:

```dart
Timer.periodic(const Duration(seconds: 1), (t) {
  final diff = nextMatch.matchDate.difference(DateTime.now());
  setState(() => _countdown = '${diff.inHours}h ${diff.inMinutes.remainder(60)}m');
});
```

---

### 7. Broadcasts & Announcements

**File:** `lib/screens/manager_control_screen.dart`

Managers can **create**, **view**, and **delete** club announcements from the Manager Control Panel.

```dart
// Create announcement — Demo Mode
DemoData.announcements.value = [
  Announcement(
    id: const Uuid().v4(),
    teamId: team.id,
    title: titleController.text,
    content: bodyController.text,
    createdBy: user.id,
    createdAt: DateTime.now(),
  ),
  ...DemoData.announcements.value,
];

// Create announcement — Live Mode
await client.from('announcements').insert({
  'team_id': teamId,
  'title': title,
  'content': content,
  'created_by': userId,
});
```

Players receive announcements in the Home Screen and are alerted via push notification when a new one is detected through the Realtime subscription.

---

### 8. Real-time Listeners

**File:** `lib/screens/dashboard_shell.dart`

When in live mode, the app subscribes to Supabase Realtime to detect database inserts:

```dart
void _subscribeToAnnouncements(String teamId) {
  _announcementSubscription = SupabaseConfig.client
      .from('announcements')
      .stream(primaryKey: ['id'])
      .eq('team_id', teamId)
      .listen((rows) {
        // Detect newly added rows
        final newIds = rows.map((r) => r['id'] as String).toSet();
        for (final id in newIds.difference(_knownAnnouncementIds)) {
          NotificationService.showNotification(
            id: id.hashCode,
            title: "📢 New Announcement",
            body: rows.firstWhere((r) => r['id'] == id)['title'],
          );
        }
        _knownAnnouncementIds.addAll(newIds);
        DemoData.announcements.value = rows
            .map((r) => Announcement.fromJson(r))
            .toList();
      });
}
```

Similar subscriptions exist for **matches** and **players**.

---

### 9. Push Notifications

**File:** `lib/core/notification_service.dart`

A static singleton wrapping `flutter_local_notifications`:

```dart
class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  // Called once at app startup
  static Future<void> initialize() async {
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings);
    // Create Android notification channel
    const channel = AndroidNotificationChannel(
      'apex_alerts', 'Apex Esports Alerts',
      description: 'Notifications for matches and announcements',
      importance: Importance.max,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  // Request OS-level permissions (Android 13+)
  static Future<void> requestPermissions() async {
    if (Platform.isAndroid) {
      await Permission.notification.request();
    }
  }

  // Show a notification
  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'apex_alerts', 'Apex Esports Alerts',
        importance: Importance.max,
        priority: Priority.high,
      ),
    );
    await _plugin.show(id, title, body, details);
  }
}
```

**Notification triggers:**

| Trigger | Title |
|---------|-------|
| Avatar updated | "Profile Updated" |
| Profile details saved | "Profile Updated" |
| New team announcement | "📢 New Announcement" |
| New match scheduled | "🎮 Match Scheduled" |
| Join request approved | Team confirmation |

---

### 10. Profile Screen & Edit Sheet

**File:** `lib/screens/profile_screen.dart`

Displays a profile card, 6-stat grid (team, role, jersey, game, matches, status), and upcoming match schedule.

```dart
// Avatar update — Demo Mode
newUrl = image.path;
DemoData.currentUser.value =
    DemoData.currentUser.value?.copyWith(avatarUrl: newUrl);

// Avatar update — Live Mode
await client.storage.from('avatars').uploadBinary(path, bytes);
newUrl = client.storage.from('avatars').getPublicUrl(path);
await client.from('profiles').update({'avatar_url': newUrl}).eq('id', userId);
```

After saving, a push notification confirms:

```dart
NotificationService.showNotification(
  id: 1,
  title: "Profile Updated",
  body: "Your avatar photo has been updated successfully.",
);
```

The **Edit Profile** bottom sheet (`EditProfileSheet`) lets users update name, phone, IGN, game role, and jersey number inline.

---

### 11. Roster Management

**File:** `lib/screens/roster_screen.dart`

**Managers** can view all players and change statuses (`active` / `benched` / `removed`). **Players** see the full team roster in read-only mode. State is kept in `DemoData.players` and mirrored to Supabase in live mode.

---

### 12. Match Scheduling

**File:** `lib/screens/matches_screen.dart`

Managers schedule matches using a form (opponent, venue, date/time picker). Matches are stored in `DemoData.matches` and Supabase's `matches` table. Match cards show status badges: `scheduled` (blue), `ongoing` (amber), `completed` (green with score), `cancelled` (grey).

---

### 13. Attendance Tracking

**File:** `lib/screens/attendance_screen.dart`

Managers mark attendance per player per match with statuses: `present`, `absent`, `late`, or `excused`.

```dart
DemoData.attendance.value = {
  ...DemoData.attendance.value,
  matchId: updatedAttendanceList,
};
```

---

### 14. Join Request Flow

**File:** `lib/screens/join_request_screen.dart`

A new player without a team lands here after profile setup:

1. **Browse Teams** — loaded from `DemoData.teams` or Supabase.
2. **Fill Details** — IGN, game role, jersey number.
3. **Submit** — creates a `Player` record with `status: 'pending'`.
4. **Wait** — redirected to `PendingApprovalScreen` until a manager approves.

```dart
final newPlayer = Player(
  id: const Uuid().v4(),
  profileId: user.id,
  teamId: _selectedTeam!.id,
  inGameName: ign,
  status: 'pending',
  joinedAt: DateTime.now(),
);
DemoData.currentPlayerRoster.value = newPlayer;
```

---

### 15. Chat System

**Files:** `lib/screens/chat_list_screen.dart`, `lib/screens/chat_room_screen.dart`

Supports both **direct** (1:1) and **group** chats. In Live Mode, messages are streamed in real-time via Supabase `.stream()`:

```dart
// Send a message
await client.from('chat_messages').insert({
  'conversation_id': conversationId,
  'sender_id': currentUser.id,
  'content': messageText,
  'type': 'text',
});
```

---

### 16. Glass UI Widgets

**File:** `lib/widgets/glass_widgets.dart`

| Widget | Description |
|--------|-------------|
| `GlassCard` | A frosted-glass container with blur, tinted border, and optional shadow. Used for modal sheets and content cards. |
| `GlassInput` | A styled `TextFormField` with prefix icon, password toggle, label, and validator support. |
| `NeonButton` | A gradient `ElevatedButton` with glowing box-shadow accent and built-in loading spinner. |

```dart
GlassCard(
  blur: 24,
  borderRadius: 24,
  child: Column(children: [...]),
);

GlassInput(
  label: "Email",
  hint: "player@apexesports.com",
  controller: emailController,
  prefixIcon: Icons.mail_outline,
  validator: (v) => v!.isEmpty ? "Required" : null,
);

NeonButton(
  text: "SIGN IN",
  isLoading: _isLoading,
  onPressed: _handleAuth,
  width: double.infinity,
);
```

---

## 🔄 Demo Mode vs Live Mode

| Feature | Demo Mode | Live Mode |
|---------|-----------|-----------|
| Auth | `DemoData.attemptLogin()` | Supabase Email Auth |
| Data | Pre-seeded `ValueNotifier` state | Supabase PostgreSQL tables |
| Realtime | Disabled | Supabase Realtime subscriptions |
| Avatar Upload | Local file path | Supabase Storage bucket |
| Notifications | Local only | Local + triggered by Realtime events |

Demo Mode activates automatically if Supabase credentials are empty or the connection fails at startup.

**Demo Login Credentials:**

| Role | Email |
|------|-------|
| Manager | `manager@apex.com` |
| Active Player | `player@apex.com` |
| New Recruit | `recruit@apex.com` |

---

## 🚀 Running the App

### Prerequisites
- Flutter SDK `^3.11.5`
- Android emulator or physical device (Android 6.0+)
- (Optional) A [Supabase](https://supabase.com) project with the required tables

### Steps

```bash
# 1. Install dependencies
flutter pub get

# 2. (Optional) Configure Supabase — edit lib/supabase_config.dart
# Replace supabaseUrl and supabaseAnonKey with your project credentials

# 3. Run the app
flutter run
```

Without Supabase credentials, the app **automatically runs in Demo Mode** with pre-seeded sample data — no backend setup required.

### Required Supabase Tables (Live Mode)
- `profiles` — user accounts
- `teams` — club teams
- `players` — roster entries
- `matches` — match schedule
- `announcements` — broadcast messages
- `attendance` — per-match attendance
- `conversations` — chat threads
- `chat_messages` — individual messages

---

## 📄 License

Built as a mini-project for educational and demonstration purposes.
#   a p e x - e s p o r t s  
 