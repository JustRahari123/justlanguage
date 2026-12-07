import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/duo_exercise.dart';
import '../models/exam.dart';
import '../models/lesson.dart';
import 'google_auth.dart';

export 'google_auth.dart' show GoogleSignInResult, RealGoogleAuth;
export 'voice.dart' show LessonAudio, VoiceInfo;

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

  String track = 'english'; // English only — there is no French track.
  String level = 'A1';

  /// Translation language the user chose: 'french' (default) or
  /// 'malagasy'. It is a translation choice for the same lessons,
  /// never a separate track. The Duolingo exercises show the chosen
  /// translation (French options become Malagasy options, and so
  /// on). In-memory in v0.1, like the voice choice; v0.2 persists it.
  String translationLang = 'french';
  void chooseTranslationLang(String value) {
    if (value != 'french' && value != 'malagasy') return;
    translationLang = value;
    notifyListeners();
  }

  bool get useMalagasy => translationLang == 'malagasy';
  bool placementDone = false;
  // No Pro subscription (locked 2026-12-07): all lessons are free,
  // so every user has full lesson access. The field stays so old
  // call sites keep working; the paywall is gone.
  bool isPro = true;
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

  /// Duolingo-style exercises for the same lesson (English–French only).
  /// Loaded together with the lesson; a bad exercise file never hides
  /// the lesson itself — the player falls back to the lesson data.
  DuoLessonData? duoLesson;
  String? duoError;
  static String? _cachedDuoJson;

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
    try {
      _cachedDuoJson ??=
          await rootBundle.loadString('lib/data/lesson_a1_01_duo.json');
      final duoData =
          jsonDecode(_cachedDuoJson!) as Map<String, dynamic>;
      final parsedDuo = DuoLessonData.fromJson(duoData);
      final duoErrorText = parsedDuo.validate();
      if (duoErrorText != null) {
        duoLesson = null;
        duoError = duoErrorText;
      } else {
        duoLesson = parsedDuo;
        duoError = null;
      }
    } catch (e) {
      duoLesson = null;
      duoError = 'Duolingo exercises could not be loaded: $e';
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
    // isPro stays true: there is no Pro subscription any more.
    // Also sign out of Google (best effort, never blocks local log-out).
    unawaited(googleAuth.signOut());
    notifyListeners();
  }

  void completePlacement(String resultLevel) {
    level = resultLevel;
    placementDone = true;
    notifyListeners();
  }

  /// English only (locked 2026-12-07): there is no French-target
  /// track. French and Malagasy are translation choices, not tracks.
  void chooseTrack(String value) {
    if (value != 'english') return;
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

  /// Mock Pro purchase — REMOVED with the Pro subscription (2026-12-07).
  /// Kept as a no-op so old call sites keep compiling; it does nothing
  /// because every user already has full lesson access. Money now
  /// comes from DET exam bookings (below), not from a subscription.
  void unlockProMock(String method) {
    isPro = true;
    notifyListeners();
  }

  void completeFullLesson(int score) {
    xp += 20;
    streak = streak == 0 ? 1 : streak;
    notifyListeners();
  }

  /// Duolingo-style lesson finished: adds the XP actually earned in
  /// the lesson (2 XP per exercise correct on the first try), counts
  /// the free words for a free teaser finish, all words for a Pro
  /// finish, and keeps the streak going.
  void completeDuoLesson(int xpEarned, int correct, int total) {
    xp += xpEarned;
    streak = streak == 0 ? 1 : streak;
    if (lesson != null) {
      final seen = isPro ? lesson!.words : lesson!.freeWords;
      for (final w in seen) {
        if (!knownWords.contains(w.word)) knownWords.add(w.word);
      }
    }
    if (!isPro) teaserDoneToday = true;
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

  // ------------------------------------------------------------------
  // Duolingo English Test (DET) — Exam section.
  // No Pro subscription: lessons are free, and JustLanguage is the
  // middleman for the real DET. Bookings are requests: the user pays
  // (mock Papi in v0.1), the owner supplies a real voucher code, and
  // the user takes the real exam at englishtest.duolingo.com.
  // ------------------------------------------------------------------

  /// Mock DET practice questions (original, Duolingo-style).
  List<DetPracticeQuestion> practiceQuestions = [];
  String? practiceError;
  static String? _cachedPracticeJson;

  Future<void> loadPractice() async {
    try {
      _cachedPracticeJson ??=
          await rootBundle.loadString('lib/data/det_practice.json');
      final data = jsonDecode(_cachedPracticeJson!) as Map<String, dynamic>;
      final parsed = (data['questions'] as List)
          .map((e) => DetPracticeQuestion.fromJson(e as Map<String, dynamic>))
          .toList();
      for (final q in parsed) {
        final error = q.validate();
        if (error != null) {
          practiceQuestions = [];
          practiceError = error;
          notifyListeners();
          return;
        }
      }
      practiceQuestions = parsed;
      practiceError = null;
    } catch (e) {
      practiceQuestions = [];
      practiceError = 'Practice test could not be loaded: $e';
    }
    notifyListeners();
  }

  /// Exam Prep units (DET preparation lessons). Loaded from data;
  /// locked until a successful one-time Exam Prep purchase.
  List<ExamPrepUnit> examPrepUnits = [];
  String? examPrepError;
  static String? _cachedExamPrepJson;

  Future<void> loadExamPrep() async {
    try {
      _cachedExamPrepJson ??=
          await rootBundle.loadString('lib/data/exam_prep.json');
      final data = jsonDecode(_cachedExamPrepJson!) as Map<String, dynamic>;
      final parsed = (data['units'] as List)
          .map((e) => ExamPrepUnit.fromJson(e as Map<String, dynamic>))
          .toList();
      for (final u in parsed) {
        final error = u.validate();
        if (error != null) {
          examPrepUnits = [];
          examPrepError = error;
          notifyListeners();
          return;
        }
      }
      examPrepUnits = parsed;
      examPrepError = null;
    } catch (e) {
      examPrepUnits = [];
      examPrepError = 'Exam Prep lessons could not be loaded: $e';
    }
    notifyListeners();
  }

  /// Exam Prep access: unlocked ONLY by a successful one-time
  /// purchase. Never unlocked on a failed or cancelled payment.
  bool examPrepUnlocked = false;
  String? examPrepPaymentMethod;
  String? examPrepPaymentError;

  /// Mock Papi payment for Exam Prep — design only in v0.1. No live
  /// Papi call, no real money is taken. In v0.2 this is replaced by
  /// the real Papi webhook: unlock ONLY on confirmed SUCCESS from
  /// Papi. `succeed: false` simulates a failed payment (used in
  /// tests): Exam Prep stays locked and an error message is set.
  void purchaseExamPrepMock(String method, {bool succeed = true}) {
    if (!succeed) {
      examPrepUnlocked = false;
      examPrepPaymentError =
          'Payment did not go through — Exam Prep is still locked. Please try again.';
      notifyListeners();
      return;
    }
    examPrepUnlocked = true;
    examPrepPaymentMethod = method;
    examPrepPaymentError = null;
    notifyListeners();
  }

  void cancelExamPrepPurchase() {
    examPrepPaymentError =
        'Payment cancelled — Exam Prep is still locked. You can try again any time.';
    notifyListeners();
  }

  /// DET bookings made in this app (local in v0.1).
  final List<DetBooking> bookings = [];

  /// Creates a booking request. Status starts at Requested; payment
  /// moves it to Paid; a voucher is attached only by the owner.
  DetBooking createBooking(DetBookingType type) {
    final booking = DetBooking(
      id: 'DET-${bookings.length + 1}',
      type: type,
    );
    bookings.add(booking);
    notifyListeners();
    return booking;
  }

  /// Owner supplies a real voucher code (from Duolingo's Global
  /// Partner Network). The app never generates a code itself — this
  /// is the only way a booking becomes "Voucher sent".
  void supplyVoucher(String bookingId, String code) {
    final i = bookings.indexWhere((b) => b.id == bookingId);
    if (i < 0) return;
    if (code.trim().isEmpty) return;
    bookings[i] = bookings[i].copyWith(
      status: DetBookingStatus.voucherSent,
      voucherCode: code.trim(),
    );
    notifyListeners();
  }
}
