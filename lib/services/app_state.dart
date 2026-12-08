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

  /// All Duolingo lesson files (A1-01..A1-10): Theme 5 Food &
  /// Restaurant (lessons 1–5) then Theme 6 Transport & Directions
  /// (lessons 1–5). Every file is validated on load; a bad file is
  /// skipped with an error instead of crashing the app.
  static const List<String> duoLessonFiles = [
    'lib/data/lesson_a1_01_duo.json',
    'lib/data/lesson_a1_02_duo.json',
    'lib/data/lesson_a1_03_duo.json',
    'lib/data/lesson_a1_04_duo.json',
    'lib/data/lesson_a1_05_duo.json',
    'lib/data/lesson_a1_06_duo.json',
    'lib/data/lesson_a1_07_duo.json',
    'lib/data/lesson_a1_08_duo.json',
    'lib/data/lesson_a1_09_duo.json',
    'lib/data/lesson_a1_10_duo.json',
  ];
  static final Map<String, String> _cachedDuoJsons = {};

  /// Every loaded Duolingo lesson, in order. `duoLesson` is the one
  /// the player opens (the first by default, or the one the learner
  /// picked from the Home lesson list).
  List<DuoLessonData> duoLessons = [];
  String? duoLessonsError;

  /// Index of the lesson the player will open, or -1 when none loaded.
  int get currentDuoIndex =>
      duoLesson == null ? -1 : duoLessons.indexOf(duoLesson!);

  /// Pick a lesson from the Home lesson list. Ignored when the index
  /// is out of range (e.g. lessons failed to load).
  void selectDuoLesson(int index) {
    if (index < 0 || index >= duoLessons.length) return;
    duoLesson = duoLessons[index];
    notifyListeners();
  }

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
    // Duolingo lessons A1-01..A1-10: load every file, validate each
    // one, and keep only the valid ones. A bad file is skipped with
    // an error instead of hiding the good lessons or crashing.
    duoLessons = [];
    duoLessonsError = null;
    for (final path in duoLessonFiles) {
      try {
        _cachedDuoJsons[path] ??= await rootBundle.loadString(path);
        final duoData =
            jsonDecode(_cachedDuoJsons[path]!) as Map<String, dynamic>;
        final parsedDuo = DuoLessonData.fromJson(duoData);
        final duoErrorText = parsedDuo.validate();
        if (duoErrorText != null) {
          duoLessonsError ??= duoErrorText;
        } else {
          duoLessons.add(parsedDuo);
        }
      } catch (e) {
        duoLessonsError ??= 'Duolingo exercises could not be loaded: $e';
      }
    }
    if (duoLessons.isNotEmpty) {
      duoLesson = duoLessons.first;
      duoError = null;
    } else {
      duoLesson = null;
      duoError = duoLessonsError ?? 'Duolingo exercises could not be loaded.';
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
  /// finish, and keeps the streak going. The lesson is also marked
  /// finished, which unlocks the next node on the Learn path.
  void completeDuoLesson(int xpEarned, int correct, int total) {
    xp += xpEarned;
    streak = streak == 0 ? 1 : streak;
    if (duoLesson != null) {
      completedDuoLessons.add(duoLessons.indexOf(duoLesson!));
    }
    if (lesson != null) {
      final seen = isPro ? lesson!.words : lesson!.freeWords;
      for (final w in seen) {
        if (!knownWords.contains(w.word)) knownWords.add(w.word);
      }
    }
    if (!isPro) teaserDoneToday = true;
    notifyListeners();
  }

  // ------------------------------------------------------------------
  // Learn path — Duolingo video study (2026-12-08): the path is
  // linear. Finishing a lesson turns its node into a green check
  // and unlocks the next node; a finished lesson stays replayable.
  // Lesson 0 is always open. A crown marks the end of each unit.
  // ------------------------------------------------------------------

  /// Indices (into duoLessons) the learner has finished, in order.
  final Set<int> completedDuoLessons = {};

  bool isDuoLessonCompleted(int index) =>
      completedDuoLessons.contains(index);

  /// Open when it is the first lesson, or the previous one is done.
  bool isDuoLessonUnlocked(int index) {
    if (index <= 0) return true;
    return completedDuoLessons.contains(index - 1);
  }

  /// The first lesson that is not finished yet (the "current" node),
  /// or the last lesson when every lesson is done.
  int get nextDuoLessonIndex {
    if (duoLessons.isEmpty) return 0;
    for (var i = 0; i < duoLessons.length; i++) {
      if (!completedDuoLessons.contains(i)) return i;
    }
    return duoLessons.length - 1;
  }

  /// True when every lesson of a unit is finished — the crown node.
  bool isUnitComplete(int unit) {
    final indices = duoLessons.asMap().entries
        .where((e) => (e.value.theme == 6 ? 2 : 1) == unit)
        .map((e) => e.key);
    var any = false;
    for (final i in indices) {
      any = true;
      if (!completedDuoLessons.contains(i)) return false;
    }
    return any;
  }

  // ------------------------------------------------------------------
  // Quests + hearts refill — Duolingo video study (2026-12-08).
  // Quests are XP milestones with progress bars: 20 / 100 / 200 XP,
  // plus a 1,000-point milestone. Hearts refill costs 50 points
  // (XP is the points currency here): at 0 hearts the learner can
  // spend 50 XP to refill and retry, or replay a finished lesson.
  // No Pro subscription and no unlimited-hearts paywall: every
  // lesson is free, so hearts are a practice gate, not a paywall.
  // ------------------------------------------------------------------

  static const List<int> questTargets = [20, 100, 200, 1000];
  static const int heartRefillCost = 50;

  double questProgress(int target) =>
      target <= 0 ? 1 : (xp / target).clamp(0.0, 1.0);

  bool questDone(int target) => xp >= target;

  /// Spend 50 XP to refill hearts. Returns false when the learner
  /// has fewer than 50 XP — nothing is spent, nothing changes.
  bool refillHeartsWithPoints() {
    if (xp < heartRefillCost) return false;
    xp -= heartRefillCost;
    notifyListeners();
    return true;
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
