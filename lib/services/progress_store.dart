import 'app_state.dart';

/// XP, streaks, badges, quests, hearts and the Learn path (Split
/// Plan A). The economy is locked (2026-12-08): +15 XP once per
/// completed lesson, 5 hearts, a 10-point heart refill, six quest
/// milestones 20/50/100/200/500/1,000. Nothing here changes a
/// number — this is only the move out of [AppState].
class ProgressStore {
  final AppState state;
  ProgressStore(this.state);

  // --- Streak freezes (Shop, Figma frame 30) ---
  bool buyStreakFreeze() {
    if (state.xp < streakFreezePriceXp) return false;
    state.mutate(() {
      state.xp -= streakFreezePriceXp;
      state.streakFreezes++;
    });
    return true;
  }

  /// A freeze saves the streak for one missed day. Returns true
  /// when a freeze was spent.
  bool useStreakFreeze() {
    if (state.streakFreezes <= 0) return false;
    state.mutate(() {
      state.streakFreezes--;
      state.freezeUsed = true;
    });
    return true;
  }

  void setRemindersEnabled(bool value) {
    state.mutate(() => state.remindersEnabled = value);
  }

  // --- Streak: at most once per day (2026-12-08) ---
  static String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Bump the streak for today. Same-day completions do not bump
  /// it twice. A gap of more than one day resets the streak to 1 —
  /// unless an owned freeze is spent, which saves it instead.
  /// Returns true when the streak actually grew. Saves but does
  /// not notify (review F-2): every current caller notifies
  /// afterwards through the [AppState.mutate] seam.
  bool recordStreakDay({DateTime? now}) {
    final today = _dateKey(now ?? DateTime.now());
    if (state.lastStreakDate == today) return false;
    if (state.lastStreakDate != null) {
      final last = DateTime.tryParse(state.lastStreakDate!);
      final todayDate = DateTime.tryParse(today);
      if (last != null && todayDate != null) {
        final gap = todayDate.difference(last).inDays;
        if (gap == 1) {
          state.streak = state.streak + 1;
        } else if (gap > 1) {
          if (state.streakFreezes > 0) {
            state.streakFreezes--;
            state.freezeUsed = true;
            state.streak = state.streak + 1;
          } else {
            state.streak = 1;
          }
        } else {
          state.streak = state.streak == 0 ? 1 : state.streak;
        }
      } else {
        state.streak = state.streak == 0 ? 1 : state.streak;
      }
    } else {
      state.streak = state.streak == 0 ? 1 : state.streak;
    }
    state.lastStreakDate = today;
    state.persist();
    return true;
  }

  // --- Badges (Figma Progress screen) ---
  void evaluateBadges(
      {required int correct, required int total, DateTime? now}) {
    final day = now ?? DateTime.now();
    void award(String id) {
      if (!state.earnedBadges.contains(id)) state.earnedBadges.add(id);
    }

    if (state.completedDuoLessons.isNotEmpty) award('first_words');
    if (state.completedDuoLessons.contains(0)) award('cafe_regular');
    if (state.streak >= 7) award('streak_7');
    if (day.weekday == DateTime.saturday || day.weekday == DateTime.sunday) {
      award('weekend_learner');
    }
    if (total > 0 && correct == total) award('perfect_lesson');
  }

  bool hasBadge(String id) => state.earnedBadges.contains(id);

  // --- Learn path (Duolingo video study, 2026-12-08) ---
  // The path is linear. Finishing a lesson turns its node into a
  // green check and unlocks the next node; a finished lesson stays
  // replayable. Lesson 0 is always open. A crown marks the end of
  // each unit.

  /// Indices (into duoLessons) the learner has finished, in order.
  bool isDuoLessonCompleted(int index) =>
      state.completedDuoLessons.contains(index);

  /// Open when it is the first lesson, or the previous one is done.
  bool isDuoLessonUnlocked(int index) {
    if (index <= 0) return true;
    return state.completedDuoLessons.contains(index - 1);
  }

  /// The first lesson that is not finished yet (the "current" node),
  /// or the last lesson when every lesson is done.
  int get nextDuoLessonIndex {
    if (state.duoLessons.isEmpty) return 0;
    for (var i = 0; i < state.duoLessons.length; i++) {
      if (!state.completedDuoLessons.contains(i)) return i;
    }
    return state.duoLessons.length - 1;
  }

  /// Which unit a lesson theme belongs to: Theme 6 is unit 2,
  /// every other theme is unit 1. One named table, shared by
  /// [isUnitComplete] (Home's ranges are the same split).
  static int unitForTheme(int theme) => theme == 6 ? 2 : 1;

  /// True when every lesson of a unit is finished — the crown node.
  bool isUnitComplete(int unit) {
    final indices = state.duoLessons.asMap().entries
        .where((e) => unitForTheme(e.value.theme) == unit)
        .map((e) => e.key);
    var any = false;
    for (final i in indices) {
      any = true;
      if (!state.completedDuoLessons.contains(i)) return false;
    }
    return any;
  }

  // --- Quests + hearts refill (Duolingo video study, 2026-12-08) ---
  // Quests are XP milestones with progress bars: 20 / 50 / 100 /
  // 200 / 500 / 1,000 XP. Hearts refill costs 10 points (XP is the
  // points currency here): at 0 hearts the learner can spend 10 XP
  // to refill and retry, or replay a finished lesson.
  // No Pro subscription and no unlimited-hearts paywall: every
  // lesson is free, so hearts are a practice gate, not a paywall.

  double questProgress(int target) =>
      target <= 0 ? 1 : (state.xp / target).clamp(0.0, 1.0);

  bool questDone(int target) => state.xp >= target;

  /// Spend 10 XP to refill hearts. Returns false when the learner
  /// has fewer than 10 XP — nothing is spent, nothing changes.
  bool refillHeartsWithPoints() {
    if (state.xp < AppState.heartRefillCost) return false;
    state.mutate(() => state.xp -= AppState.heartRefillCost);
    return true;
  }

  void completeDailyQuiz(int score, int total) {
    state.mutate(() {
      state.dailyQuizDoneToday = true;
      state.dailyQuizScore = score;
      state.dailyQuizTotal = total;
      state.xp += score * 2;
      recordStreakDay();
    });
  }

  /// Duolingo-style lesson finished (economy locked 2026-12-08):
  /// +15 XP ONCE per completed lesson — replaying a finished lesson
  /// awards 0 XP and does not bump the streak again. The `xpEarned`
  /// argument is kept for call-site compatibility and is ignored:
  /// the award is always the fixed lesson-completion bonus. The
  /// per-exercise +2 XP lives only in DuoProgress (the in-lesson
  /// score shown while playing). The lesson is marked finished,
  /// which unlocks the next node on the Learn path.
  void completeDuoLesson(int xpEarned, int correct, int total) {
    state.mutate(() {
      final alreadyDone = state.duoLesson != null &&
          state.completedDuoLessons
              .contains(state.duoLessons.indexOf(state.duoLesson!));
      if (!alreadyDone) {
        state.xp += AppState.lessonCompletionXp;
        recordStreakDay();
      }
      if (state.duoLesson != null) {
        state.completedDuoLessons.add(state.duoLessons.indexOf(state.duoLesson!));
      }
      evaluateBadges(correct: correct, total: total);
      if (state.lesson != null) {
        // No Pro subscription: every user sees all words.
        for (final w in state.lesson!.words) {
          if (!state.knownWords.contains(w.word)) {
            state.knownWords.add(w.word);
          }
        }
      }
    });
  }
}
