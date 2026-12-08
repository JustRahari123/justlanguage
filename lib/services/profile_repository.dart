import 'dart:async';
import 'app_state.dart';
import 'profile_store.dart';

/// Persistence for one learner profile (Split Plan A, review F-2
/// and F-3): the single source of truth for the persisted field
/// list. The snapshot-out ([currentProfile]), the snapshot-in
/// ([applyProfile]) and the logout reset ([resetForLogout]) all
/// live here, so adding one persisted field is one edit here plus
/// the field itself — not three coordinated edits in three shapes.
///
/// Saving never throws: a storage failure must never crash the app
/// or block learning, so every save is fire-and-forget with errors
/// swallowed.
class ProfileRepository {
  final ProfileStore store;
  ProfileRepository(this.store);

  LearnerProfile currentProfile(AppState s) => LearnerProfile(
        name: s.userName ?? 'Learner',
        email: s.userEmail ?? '',
        level: s.level,
        placementDone: s.placementDone,
        onboardingDone: s.onboardingDone,
        translationLang: s.translationLang,
        xp: s.xp,
        streak: s.streak,
        completedDuoLessons: s.completedDuoLessons.toList()..sort(),
        knownWords: List.of(s.knownWords),
        dailyGoalXp: s.dailyGoalXp,
        photoBase64: s.profilePhotoBase64,
        examPrepUnlocked: s.examPrepUnlocked,
        examPrepPaymentMethod: s.examPrepPaymentMethod,
        enrollments: Map.of(s.enrollments),
        activeCourseLang: s.activeCourseLang,
        lastStreakDate: s.lastStreakDate,
        streakFreezes: s.streakFreezes,
        freezeUsed: s.freezeUsed,
        remindersEnabled: s.remindersEnabled,
        earnedBadges: List.of(s.earnedBadges),
      );

  void saveProfile(AppState s) {
    final email = s.userEmail;
    if (email == null || email.isEmpty) return;
    try {
      unawaited(store.save(currentProfile(s)).catchError((_) {}));
    } catch (_) {
      // Intentionally ignored: saving must never break learning.
    }
  }

  void applyProfile(AppState s, LearnerProfile saved) {
    s.userName = saved.name;
    s.userEmail = saved.email;
    s.level = saved.level;
    s.placementDone = saved.placementDone;
    s.onboardingDone = saved.onboardingDone;
    s.translationLang = saved.translationLang;
    s.xp = saved.xp;
    s.streak = saved.streak;
    s.completedDuoLessons
      ..clear()
      ..addAll(saved.completedDuoLessons);
    s.knownWords
      ..clear()
      ..addAll(saved.knownWords);
    s.dailyGoalXp = saved.dailyGoalXp;
    s.profilePhotoBase64 = saved.photoBase64;
    s.examPrepUnlocked = saved.examPrepUnlocked;
    s.examPrepPaymentMethod = saved.examPrepPaymentMethod;
    s.enrollments
      ..clear()
      ..addAll(saved.enrollments);
    s.activeCourseLang = saved.activeCourseLang;
    // `track` is the legacy alias of the active course language:
    // restore it together with `activeCourseLang`, or after a
    // restart the track reverts to 'english' while the course
    // stays French.
    s.track = saved.activeCourseLang;
    s.lastStreakDate = saved.lastStreakDate;
    s.streakFreezes = saved.streakFreezes;
    s.freezeUsed = saved.freezeUsed;
    s.remindersEnabled = saved.remindersEnabled;
    s.earnedBadges
      ..clear()
      ..addAll(saved.earnedBadges);
    // Grandfathering: profiles saved before the paid model (no
    // enrolments) that already have progress keep their English
    // class active — a returning learner is never locked out of
    // lessons they already started.
    if (s.enrollments.isEmpty && (s.xp > 0 || s.completedDuoLessons.isNotEmpty)) {
      s.enrollments['english'] = const CourseEnrollment(
        language: CourseLanguage.english,
        plan: CoursePlan.starter,
        paymentState: ClassPaymentState.successful,
      );
      s.activeCourseLang = 'english';
      s.track = 'english';
    }
  }

  /// Restore the last signed-in account at startup. Returns true
  /// when a saved profile was found and applied (the app then opens
  /// straight to Home — no auth, no onboarding, no placement test).
  /// Returns false for a brand-new install / no saved account.
  Future<bool> restoreSession(AppState s) async {
    try {
      final email = await store.lastEmail();
      if (email == null || email.isEmpty) return false;
      final saved = await store.load(email);
      if (saved == null) return false;
      applyProfile(s, saved);
      s.refresh();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Sign-in for an email that may already have a saved profile:
  /// a returning account gets its saved name, level, placement
  /// result and progress back; a new email starts fresh with the
  /// name given at sign-up. Called after email/password sign-up,
  /// email login and Google sign-in alike.
  Future<void> restoreOrCreate(
      AppState s, String email, String fallbackName) async {
    try {
      final saved = await store.load(email);
      if (saved != null) {
        applyProfile(s, saved);
      } else {
        saveProfile(s);
      }
    } catch (_) {
      // Intentionally ignored: a storage failure must never block
      // sign-in; the learner just starts with the given name.
    }
    s.refresh();
  }

  /// Reset the account state for log-out (review F-3). The saved
  /// profile stays on the phone: logging back in with the same
  /// account restores placement, progress and photo, and never
  /// shows the placement test again. Only the in-memory account
  /// state is cleared — including the daily per-account flags
  /// (`teaserDoneToday`, the daily-quiz result) and the legacy
  /// `track` alias, so a second account on the same phone cannot
  /// inherit the first account's daily state. Loaded lesson
  /// content (`lesson`, `duoLessons`, practice questions) is
  /// deliberately NOT cleared: it is identical for every account,
  /// and clearing it without a reload would leave Home empty
  /// after a logout + login without a restart.
  void resetForLogout(AppState s) {
    try {
      unawaited(store.setLastEmail(null).catchError((_) {}));
    } catch (_) {
      // Intentionally ignored.
    }
    s.userName = null;
    s.userEmail = null;
    s.placementDone = false;
    s.onboardingDone = false;
    s.profilePhotoBase64 = null;
    s.level = 'A1';
    s.translationLang = 'french';
    s.xp = 0;
    s.streak = 0;
    s.dailyGoalXp = 20;
    s.completedDuoLessons.clear();
    s.knownWords.clear();
    s.examPrepUnlocked = false;
    s.examPrepPaymentMethod = null;
    s.enrollments.clear();
    s.activeCourseLang = 'english';
    s.track = 'english';
    s.lastStreakDate = null;
    s.streakFreezes = 0;
    s.freezeUsed = false;
    s.remindersEnabled = false;
    s.earnedBadges.clear();
    s.teaserDoneToday = false;
    s.dailyQuizDoneToday = false;
    s.dailyQuizScore = 0;
    s.dailyQuizTotal = 0;
  }
}
