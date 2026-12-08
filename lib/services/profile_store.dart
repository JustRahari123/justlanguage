import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// A learner's saved account, stored locally on the phone (v0.1 —
/// real Supabase sync is v0.2). One profile per email address, so a
/// returning learner gets their own placement result, progress and
/// photo back, and a brand-new email starts fresh.
///
/// The placement test is for NEW users only: once a profile has
/// `placementDone == true`, the app must never show the placement
/// test to that account again — not on reopen, not on restart, not
/// after an update, not after logging out and back in with the same
/// account. Only an email with no saved profile ever sees it.
class LearnerProfile {
  final String name;
  final String email;
  final String level;
  final bool placementDone;
  final bool onboardingDone;
  final String translationLang;
  final int xp;
  final int streak;
  final List<int> completedDuoLessons;
  final List<String> knownWords;
  final int dailyGoalXp;
  final String? photoBase64;
  final bool examPrepUnlocked;
  final String? examPrepPaymentMethod;

  const LearnerProfile({
    required this.name,
    required this.email,
    this.level = 'A1',
    this.placementDone = false,
    this.onboardingDone = false,
    this.translationLang = 'french',
    this.xp = 0,
    this.streak = 0,
    this.completedDuoLessons = const [],
    this.knownWords = const [],
    this.dailyGoalXp = 20,
    this.photoBase64,
    this.examPrepUnlocked = false,
    this.examPrepPaymentMethod,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'level': level,
        'placementDone': placementDone,
        'onboardingDone': onboardingDone,
        'translationLang': translationLang,
        'xp': xp,
        'streak': streak,
        'completedDuoLessons': completedDuoLessons,
        'knownWords': knownWords,
        'dailyGoalXp': dailyGoalXp,
        'photoBase64': photoBase64,
        'examPrepUnlocked': examPrepUnlocked,
        'examPrepPaymentMethod': examPrepPaymentMethod,
      };

  factory LearnerProfile.fromJson(Map<String, dynamic> json) =>
      LearnerProfile(
        name: (json['name'] as String?) ?? 'Learner',
        email: (json['email'] as String?) ?? '',
        level: (json['level'] as String?) ?? 'A1',
        placementDone: json['placementDone'] == true,
        onboardingDone: json['onboardingDone'] == true,
        translationLang: (json['translationLang'] as String?) ?? 'french',
        xp: (json['xp'] as num?)?.toInt() ?? 0,
        streak: (json['streak'] as num?)?.toInt() ?? 0,
        completedDuoLessons: ((json['completedDuoLessons'] as List?) ?? [])
            .map((e) => (e as num).toInt())
            .toList(),
        knownWords: ((json['knownWords'] as List?) ?? [])
            .map((e) => e.toString())
            .toList(),
        dailyGoalXp: (json['dailyGoalXp'] as num?)?.toInt() ?? 20,
        photoBase64: json['photoBase64'] as String?,
        examPrepUnlocked: json['examPrepUnlocked'] == true,
        examPrepPaymentMethod: json['examPrepPaymentMethod'] as String?,
      );
}

/// Storage for learner profiles. The app uses
/// [SharedPrefsProfileStore]; tests use [MemoryProfileStore].
abstract class ProfileStore {
  Future<LearnerProfile?> load(String email);
  Future<void> save(LearnerProfile profile);
  Future<String?> lastEmail();
  Future<void> setLastEmail(String? email);
}

/// Real storage: SharedPreferences on the phone. The photo is kept
/// small (the picker downscales to 512px, quality 70) so the base64
/// text fits comfortably in preferences.
///
/// Robustness: every platform call is raced against a 3-second
/// timeout. If the storage plugin ever wedges, sign-in and learning
/// keep working with no saved profile instead of hanging forever.
class SharedPrefsProfileStore implements ProfileStore {
  static const String _lastEmailKey = 'jl_last_email';
  static String _keyFor(String email) => 'jl_profile_${email.trim().toLowerCase()}';

  Future<SharedPreferences> _prefs() => SharedPreferences.getInstance()
      .timeout(const Duration(seconds: 3),
          onTimeout: () => throw StateError('profile storage timed out'));

  @override
  Future<LearnerProfile?> load(String email) async {
    final prefs = await _prefs();
    final raw = prefs.getString(_keyFor(email));
    if (raw == null || raw.isEmpty) return null;
    try {
      return LearnerProfile.fromJson(
          jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      // A corrupt saved profile must never block sign-in: treat it
      // as no profile (a genuinely new user), never crash.
      return null;
    }
  }

  @override
  Future<void> save(LearnerProfile profile) async {
    final prefs = await _prefs();
    await prefs.setString(_keyFor(profile.email), jsonEncode(profile.toJson()));
    await prefs.setString(_lastEmailKey, profile.email);
  }

  @override
  Future<String?> lastEmail() async {
    final prefs = await _prefs();
    return prefs.getString(_lastEmailKey);
  }

  @override
  Future<void> setLastEmail(String? email) async {
    final prefs = await _prefs();
    if (email == null) {
      await prefs.remove(_lastEmailKey);
    } else {
      await prefs.setString(_lastEmailKey, email);
    }
  }
}

/// In-memory store for widget/unit tests — same contract, no
/// platform plugin, so tests never touch SharedPreferences.
class MemoryProfileStore implements ProfileStore {
  final Map<String, LearnerProfile> profiles = {};
  String? _lastEmail;

  @override
  Future<LearnerProfile?> load(String email) async =>
      profiles[email.trim().toLowerCase()];

  @override
  Future<void> save(LearnerProfile profile) async {
    profiles[profile.email.trim().toLowerCase()] = profile;
    _lastEmail = profile.email;
  }

  @override
  Future<String?> lastEmail() async => _lastEmail;

  @override
  Future<void> setLastEmail(String? email) async {
    _lastEmail = email;
  }
}
