import '../models/duo_exercise.dart';

/// Pure-Dart controller for one lesson play-through (Split Plan B).
///
/// Owns the in-lesson state that used to live as fields on
/// `_LessonPlayerScreenState`: the [DuoProgress], the current
/// answer selection, the matched pairs, the built word-order
/// sentence, the speak state, and the completion flag. No widgets,
/// no audio, no [AppState] — unit-testable like [DuoProgress].
///
/// Completion recording lives here (review F-4): [check] returns
/// true exactly once, when the answer just completed the lesson, so
/// the player shell can record it synchronously from the event
/// handler instead of as a side effect of rendering the complete
/// screen. A wrong answer never completes the lesson: [DuoProgress.
/// record] stays on the same exercise after a wrong answer (the
/// F-7 fix), so the last exercise stays retriable too.
class LessonSession {
  DuoProgress? progress;
  int? selected;
  bool answered = false;
  bool wasCorrect = false;
  int mistakes = 0;
  String? selectedEn;
  final Map<String, String> matched = {};
  final List<String> built = [];
  bool spoken = false;
  bool finishRecorded = false;
  bool micHelp = false;
  final Set<int> spokenLines = {};

  /// Create the progress on first use, from the lesson being played.
  /// Idempotent: later calls return the same progress.
  DuoProgress ensureProgress(DuoLessonData d) {
    progress ??= DuoProgress(
      total: d.exercises.length,
      startingHearts: d.startingHearts,
      xpPerExercise: d.xpPerExercise,
    );
    return progress!;
  }

  void resetAnswer() {
    selected = null;
    answered = false;
    wasCorrect = false;
    mistakes = 0;
    selectedEn = null;
    matched.clear();
    built.clear();
    spoken = false;
  }

  /// Record one checked answer. Returns true when this answer just
  /// completed the lesson and completion has not been recorded yet.
  /// The caller records completion (once) when this returns true.
  bool check(DuoExercise ex, bool correctFirstTry) {
    final p = progress!;
    answered = true;
    wasCorrect = correctFirstTry;
    p.record(correctFirstTry);
    if (p.isComplete && !finishRecorded) {
      finishRecorded = true;
      return true;
    }
    return false;
  }

  void continueLesson() => resetAnswer();

  /// Wrong answer: retry the SAME question. The heart is already
  /// lost; retrying costs no extra heart. [DuoProgress.record]
  /// stays on the exercise after a wrong answer, so retrying is
  /// just clearing the answer state — there is no index to step
  /// back from, including on the last exercise.
  void retryCurrent() => resetAnswer();

  void retryLesson() {
    progress?.reset();
    resetAnswer();
    finishRecorded = false;
  }

  /// The learner recorded (or tapped "I said it") for one speak
  /// exercise, identified by its lesson index.
  void markSpoken(int index) {
    spokenLines.add(index);
    spoken = true;
  }

  void toggleSpoken(int index) {
    spoken = !spoken;
    if (spoken) {
      spokenLines.add(index);
    } else {
      spokenLines.remove(index);
    }
  }

  void toggleMicHelp() => micHelp = !micHelp;

  void hideMicHelp() => micHelp = false;
}
