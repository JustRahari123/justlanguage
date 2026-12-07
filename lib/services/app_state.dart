import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/lesson.dart';
import 'google_auth.dart';

export 'google_auth.dart' show GoogleSignInResult, RealGoogleAuth;

/// App state — local in this version, real Google Sign-In included.
/// v0.2 replaces the local account store with Supabase Auth + Edge
/// Functions (server-side gate, Antananarivo time). No live keys here.
class AppState extends ChangeNotifier {
  /// Real Google Sign-In (google_sign_in package). Injectable for tests:
  /// tests use the default instance, which fails cleanly without a
  /// platform plugin instead of ever faking a Google account.
  /// Constructing this is cheap and touches NO platform code: the
  /// GoogleSignIn platform object is created lazily, only when the
  /// user taps "Continue with Google" (see google_auth.dart). That
  /// is why creating AppState at startup cannot crash the app.
  final RealGoogleAuth googleAuth;

  AppState({RealGoogleAuth? googleAuth})
      : googleAuth = googleAuth ?? RealGoogleAuth();
  String? userName;
  String? userEmail;
  bool get isLoggedIn => userEmail != null;

  String track = 'english'; // english | french
  String level = 'A1';
  bool placementDone = false;
  bool isPro = false;
  int xp = 0;
  int streak = 0;

  bool teaserDoneToday = false;
  bool dailyQuizDoneToday = false;
  int dailyQuizScore = 0;
  int dailyQuizTotal = 0;

  /// Words the user has seen (free: teaser words only; Pro: all 8).
  final List<String> knownWords = [];

  Lesson? lesson;
  String? lessonError;

  /// The bundled lesson file is immutable per app build, so a successful
  /// read is cached: "Try again" after a failed load re-parses the same
  /// bytes instead of re-reading the bundle, and a transient read failure
  /// is not cached (the `??=` only stores a successful read), so a real
  /// retry still re-reads. This also keeps widget tests fast: in the
  /// test environment a second `rootBundle.loadString` for the same asset
  /// never completes when awaited without a pump, so tests share the
  /// first successful read.
  static String? _cachedLessonJson;

  Future<void> loadLesson() async {
    try {
      _cachedLessonJson ??=
          await rootBundle.loadString('lib/data/lesson_a1_01.json');
      final data = jsonDecode(_cachedLessonJson!) as Map<String, dynamic>;
      final parsed = Lesson.fromJson(data);
      final error = parsed.validate();
      if (error != null) {
        lesson = null;
        lessonError = error;
      } else {
        lesson = parsed;
        lessonError = null;
      }
    } catch (e) {
      lesson = null;
      lessonError = 'This lesson could not be loaded: $e';
    }
    // A lesson-load failure must never kill the app: the lesson
    // screen shows "Try again" instead. Guard the notify too, so a
    // listener error cannot turn a bad lesson file into a crash.
    try {
      notifyListeners();
    } catch (_) {
      // Intentionally ignored: the lesson state is already set above.
    }
  }

  void signUp(String name, String email) {
    userName = name;
    userEmail = email;
    notifyListeners();
  }

  /// Real Google Sign-In: opens the Google account picker and signs in
  /// with the real Google account the user chooses. Returns success
  /// only when Google returns a real account. A cancelled or failed
  /// sign-in returns a failure message and logs nobody in — there is
  /// no mock Google user any more.
  Future<GoogleSignInResult> signInWithGoogle() async {
    final result = await googleAuth.signIn();
    if (result.success) {
      userName = result.name;
      userEmail = result.email;
      notifyListeners();
    }
    return result;
  }

  void logOut() {
    userName = null;
    userEmail = null;
    placementDone = false;
    isPro = false;
    // Also sign out of Google (best effort, never blocks local log-out).
    unawaited(googleAuth.signOut());
    notifyListeners();
  }

  void completePlacement(String resultLevel) {
    level = resultLevel;
    placementDone = true;
    notifyListeners();
  }

  void chooseTrack(String value) {
    track = value;
    notifyListeners();
  }

  void completeTeaser() {
    teaserDoneToday = true;
    xp += 5;
    streak = streak == 0 ? 1 : streak;
    if (lesson != null) {
      for (final w in lesson!.freeWords) {
        if (!knownWords.contains(w.word)) knownWords.add(w.word);
      }
    }
    notifyListeners();
  }

  /// Mock Pro purchase — design only. No live Papi call in v0.1.
  /// In v0.2 this is replaced by the Papi webhook: Pro unlocks only on
  /// confirmed SUCCESS from Papi, never on initiation.
  void unlockProMock(String method) {
    isPro = true;
    if (lesson != null) {
      for (final w in lesson!.words) {
        if (!knownWords.contains(w.word)) knownWords.add(w.word);
      }
    }
    notifyListeners();
  }

  void completeFullLesson(int score) {
    xp += 20;
    streak = streak == 0 ? 1 : streak;
    notifyListeners();
  }

  void completeDailyQuiz(int score, int total) {
    dailyQuizDoneToday = true;
    dailyQuizScore = score;
    dailyQuizTotal = total;
    xp += score * 2;
    streak = streak == 0 ? 1 : streak;
    notifyListeners();
  }
}

/// Simulated audio in v0.1: real MP3 files (27 for A1-01) are a v0.2 item.
/// This keeps the Listen/Speak UI fully testable now, with an honest
/// "Audio preview" label — it never claims to play a real recording.
class AudioPreview extends ChangeNotifier {
  String? playingLabel;
  bool slow = true;

  Future<void> play(String label) async {
    playingLabel = label;
    notifyListeners();
    await Future<void>.delayed(const Duration(seconds: 2));
    if (playingLabel == label) {
      playingLabel = null;
      notifyListeners();
    }
  }

  void toggleSpeed() {
    slow = !slow;
    notifyListeners();
  }
}
