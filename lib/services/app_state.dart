import 'dart:async';
import 'package:flutter/material.dart';
import '../models/duo_exercise.dart';
import '../models/exam.dart';
import '../models/lesson.dart';
import '../models/subscription.dart';
import 'enrollment_store.dart';
import 'exam_store.dart';
import 'google_auth.dart';
import 'lesson_loader.dart';
import 'profile_repository.dart';
import 'profile_store.dart';
import 'progress_store.dart';

export 'google_auth.dart' show GoogleSignInResult, RealGoogleAuth;
export 'voice.dart' show LessonAudio, VoiceInfo;
export '../models/subscription.dart';

/// App state — local in this version, real Google Sign-In included.
/// v0.2 replaces the local account store with Supabase Auth + Edge
/// Functions (server-side gate, Antananarivo time). No live keys here.
///
/// Façade (Split Plan A): the domains live in one store each —
/// [ProfileRepository] (persistence), [EnrollmentStore] (courses +
/// simulated payments), [ProgressStore] (XP / streaks / badges /
/// quests / hearts / Learn path), [ContentLoader] (lesson JSON),
/// [ExamStore] (Exam Prep + DET bookings). This class keeps the
/// public fields and API every screen and test uses, owns auth,
/// and forwards to the stores. Do not add real Supabase/Papi logic
/// here; it belongs in the stores.
class AppState extends ChangeNotifier {
  /// Real Google Sign-In (google_sign_in package). Injectable for tests:
  /// tests use the default instance, which fails cleanly without a
  /// platform plugin instead of ever faking a Google account.
  /// Constructing this is cheap and touches NO platform code: the
  /// GoogleSignIn platform object is created lazily, only when the
  /// user taps "Continue with Google" (see google_auth.dart). That
  /// is why creating AppState at startup cannot crash the app.
  final RealGoogleAuth googleAuth;

  /// Persistent profile storage (SharedPreferences on the phone,
  /// injectable for tests). Every account change is saved here, so a
  /// returning learner never re-does the placement test and never
  /// loses progress, hearts, XP or their photo.
  final ProfileStore store;

  late final ProfileRepository _profiles;
  late final EnrollmentStore _enrollment;
  late final ProgressStore _progress;
  late final ExamStore _exam;
  final ContentLoader _loader = ContentLoader();

  AppState({RealGoogleAuth? googleAuth, ProfileStore? store})
      : googleAuth = googleAuth ?? RealGoogleAuth(),
        store = store ?? SharedPrefsProfileStore() {
    _profiles = ProfileRepository(this.store);
    _enrollment = EnrollmentStore(this);
    _progress = ProgressStore(this);
    _exam = ExamStore(this);
  }

  /// Notify listeners. Public so the domain stores can refresh the
  /// UI through the façade instead of reaching for the protected
  /// [ChangeNotifier.notifyListeners] member.
  void refresh() => notifyListeners();

  /// The one mutate → persist → notify seam (review F-2): every
  /// store mutation goes through here, so no method can forget
  /// the save or the notify half of the pair.
  void mutate(void Function() change) {
    change();
    _saveProfile();
    notifyListeners();
  }

  /// Persist without notifying. Only [ProgressStore.recordStreakDay]
  /// uses this: it saves, and its callers notify afterwards.
  void persist() => _saveProfile();

  void _saveProfile() => _profiles.saveProfile(this);

  String? userName;
  String? userEmail;
  bool get isLoggedIn => userEmail != null;

  /// The learner's profile photo, base64 text (downscaled at pick
  /// time). Null when no photo was chosen yet.
  String? profilePhotoBase64;

  /// Daily XP goal the learner chose in Profile (default 20 XP).
  int dailyGoalXp = 20;

  /// Onboarding (the 3 intro slides) is shown once per account,
  /// like the placement test — never again after it is done.
  bool onboardingDone = false;

  String track = 'english';
  String level = 'A1';

  // ------------------------------------------------------------------
  // Paid model (2026-12-08): English AND French courses, each with
  // its own plan, payment state and placement level. A class is
  // active ONLY after a successful (simulated) payment. `track`
  // stays as the legacy alias of the active course language.
  // ------------------------------------------------------------------
  final Map<String, CourseEnrollment> enrollments = {};
  String activeCourseLang = 'english';
  String? lastStreakDate; // yyyy-MM-dd of the last streak day
  int streakFreezes = 0;
  bool freezeUsed = false;
  bool remindersEnabled = false;
  final List<String> earnedBadges = [];

  static const int lessonCompletionXp = 15;

  String get activeCourseName => _enrollment.activeCourseName;
  CourseEnrollment? enrollmentFor(String lang) =>
      _enrollment.enrollmentFor(lang);
  bool isCourseActive(String lang) => _enrollment.isCourseActive(lang);
  bool get hasActiveCourse => _enrollment.hasActiveCourse;
  ClassPaymentState paymentStateFor(String lang) =>
      _enrollment.paymentStateFor(lang);
  String get activePaymentLabel => _enrollment.activePaymentLabel;

  void chooseCourseLanguage(String lang) =>
      _enrollment.chooseCourseLanguage(lang);
  void choosePlan(String lang, String plan) =>
      _enrollment.choosePlan(lang, plan);
  void startPayment(String lang, String method) =>
      _enrollment.startPayment(lang, method);
  void simulatePaymentResult(String lang, {bool succeed = true}) =>
      _enrollment.simulatePaymentResult(lang, succeed: succeed);
  void cancelPayment(String lang) => _enrollment.cancelPayment(lang);
  void enterGracePeriod(String lang) => _enrollment.enterGracePeriod(lang);
  void setClassPlacementLevel(String lang, String resultLevel) =>
      _enrollment.setClassPlacementLevel(lang, resultLevel);
  bool classPlacementDone(String lang) =>
      _enrollment.classPlacementDone(lang);

  /// Course language: English or French (2026-12-08). French and
  /// Malagasy remain translation choices for the lessons, not
  /// tracks — this chooses the course itself.
  void chooseTrack(String value) => _enrollment.chooseTrack(value);

  // --- Streak freezes (Shop, Figma frame 30) ---
  bool buyStreakFreeze() => _progress.buyStreakFreeze();
  bool useStreakFreeze() => _progress.useStreakFreeze();
  void setRemindersEnabled(bool value) =>
      _progress.setRemindersEnabled(value);
  bool recordStreakDay({DateTime? now}) =>
      _progress.recordStreakDay(now: now);

  // --- Badges (Figma Progress screen) ---
  bool hasBadge(String id) => _progress.hasBadge(id);

  /// Translation language the user chose: 'french' (default) or
  /// 'malagasy'. It is a translation choice for the same lessons,
  /// never a separate track. The Duolingo exercises show the chosen
  /// translation (French options become Malagasy options, and so
  /// on). In-memory in v0.1, like the voice choice; v0.2 persists it.
  String translationLang = 'french';
  void chooseTranslationLang(String value) {
    if (value != 'french' && value != 'malagasy') return;
    mutate(() => translationLang = value);
  }

  /// Restore the last signed-in account at startup. Returns true
  /// when a saved profile was found and applied (the app then opens
  /// straight to Home — no auth, no onboarding, no placement test).
  /// Returns false for a brand-new install / no saved account.
  Future<bool> restoreSession() => _profiles.restoreSession(this);

  /// Sign-in for an email that may already have a saved profile:
  /// a returning account gets its saved name, level, placement
  /// result and progress back; a new email starts fresh with the
  /// name given at sign-up. Called after email/password sign-up,
  /// email login and Google sign-in alike.
  Future<void> _restoreOrCreate(String email, String fallbackName) =>
      _profiles.restoreOrCreate(this, email, fallbackName);

  /// True only for a signed-in learner who has never taken the
  /// placement test — the only case that ever sees it.
  bool get needsPlacement => isLoggedIn && !placementDone;

  /// Change the display name (Profile screen). Saved at once, so
  /// the new name shows on Home and survives a restart.
  void updateDisplayName(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return;
    mutate(() => userName = clean);
  }

  /// Save a new profile photo (base64 text from the image picker).
  /// Pass null to remove the photo.
  void setProfilePhoto(String? base64) {
    mutate(() => profilePhotoBase64 = base64);
  }

  void removeProfilePhoto() => setProfilePhoto(null);

  /// Daily XP goal (10, 20 or 50 XP). Saved at once.
  void setDailyGoal(int goalXp) {
    mutate(() => dailyGoalXp = goalXp.clamp(5, 100));
  }

  void markOnboardingDone() {
    mutate(() => onboardingDone = true);
  }

  bool get useMalagasy => translationLang == 'malagasy';
  bool placementDone = false;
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

  Future<void> loadLesson() async {
    final bundle = await _loader.loadLessonBundle();
    lesson = bundle.lesson;
    lessonError = bundle.lessonError;
    duoLessons = bundle.duoLessons;
    duoLessonsError = bundle.duoLessonsError;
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

  Future<void> signUp(String name, String email) async {
    userName = name;
    userEmail = email;
    notifyListeners();
    // A returning email gets its saved profile back (name, level,
    // placement, progress); a new email starts fresh and is saved.
    // Awaited by the auth screen, so the next screen already knows
    // whether this learner still needs onboarding or placement.
    await _restoreOrCreate(email, name);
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
      // Same rule as email sign-in: a returning Google account gets
      // its saved profile back; a new one starts fresh.
      await _restoreOrCreate(result.email!, result.name ?? 'Learner');
    }
    return result;
  }

  void logOut() {
    _profiles.resetForLogout(this);
    _exam.resetForLogout();
    // Also sign out of Google (best effort, never blocks local log-out).
    unawaited(googleAuth.signOut());
    notifyListeners();
  }

  void completePlacement(String resultLevel) {
    mutate(() {
      level = resultLevel;
      placementDone = true;
    });
  }

  /// Duolingo-style lesson finished — see [ProgressStore.
  /// completeDuoLesson] for the locked economy.
  void completeDuoLesson(int xpEarned, int correct, int total) =>
      _progress.completeDuoLesson(xpEarned, correct, total);

  // ------------------------------------------------------------------
  // Learn path — Duolingo video study (2026-12-08): the path is
  // linear. Finishing a lesson turns its node into a green check
  // and unlocks the next node; a finished lesson stays replayable.
  // Lesson 0 is always open. A crown marks the end of each unit.
  // ------------------------------------------------------------------

  /// Indices (into duoLessons) the learner has finished, in order.
  final Set<int> completedDuoLessons = {};

  bool isDuoLessonCompleted(int index) =>
      _progress.isDuoLessonCompleted(index);
  bool isDuoLessonUnlocked(int index) =>
      _progress.isDuoLessonUnlocked(index);
  int get nextDuoLessonIndex => _progress.nextDuoLessonIndex;
  bool isUnitComplete(int unit) => _progress.isUnitComplete(unit);

  // ------------------------------------------------------------------
  // Quests + hearts refill — Duolingo video study (2026-12-08).
  // Quests are XP milestones with progress bars: 20 / 50 / 100 /
  // 200 / 500 / 1,000 XP. Hearts refill costs 10 points (XP is the
  // points currency here): at 0 hearts the learner can spend 10 XP
  // to refill and retry, or replay a finished lesson.
  // No Pro subscription and no unlimited-hearts paywall: every
  // lesson is free, so hearts are a practice gate, not a paywall.
  // ------------------------------------------------------------------

  static const List<int> questTargets = [20, 50, 100, 200, 500, 1000];
  static const int heartRefillCost = 10;

  double questProgress(int target) => _progress.questProgress(target);
  bool questDone(int target) => _progress.questDone(target);
  bool refillHeartsWithPoints() => _progress.refillHeartsWithPoints();
  void completeDailyQuiz(int score, int total) =>
      _progress.completeDailyQuiz(score, total);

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

  Future<void> loadPractice() async {
    final result = await _loader.loadPractice();
    practiceQuestions = result.value ?? [];
    practiceError = result.error;
    notifyListeners();
  }

  /// Exam Prep units (DET preparation lessons). Loaded from data;
  /// locked until a successful one-time Exam Prep purchase.
  List<ExamPrepUnit> examPrepUnits = [];
  String? examPrepError;

  Future<void> loadExamPrep() async {
    final result = await _loader.loadExamPrep();
    examPrepUnits = result.value ?? [];
    examPrepError = result.error;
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
  void purchaseExamPrepMock(String method, {bool succeed = true}) =>
      _exam.purchaseExamPrepMock(method, succeed: succeed);
  void cancelExamPrepPurchase() => _exam.cancelExamPrepPurchase();

  /// DET bookings made in this app (local in v0.1).
  final List<DetBooking> bookings = [];

  /// Creates a booking request. Status starts at Requested; payment
  /// moves it to Paid; a voucher is attached only by the owner.
  DetBooking createBooking(DetBookingType type) =>
      _exam.createBooking(type);

  /// Owner supplies a real voucher code (from Duolingo's Global
  /// Partner Network). The app never generates a code itself — this
  /// is the only way a booking becomes "Voucher sent".
  void supplyVoucher(String bookingId, String code) =>
      _exam.supplyVoucher(bookingId, code);
}
