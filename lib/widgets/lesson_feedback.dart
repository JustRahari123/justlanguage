import 'package:flutter/material.dart';
import '../main.dart';
import '../models/duo_exercise.dart';
import '../services/app_state.dart';
import 'exercise_views.dart';
import 'illustrations.dart';

/// Duolingo-style feedback bar, fixed at the bottom of the screen
/// after answering: mint when correct ("Correct! +2 XP"), coral when
/// wrong ("Not quite. −1 heart" + the correct answer), with a big
/// white CONTINUE button. A wrong answer shakes once
/// (JLAnswerFeedback).
class LessonFeedbackBar extends StatelessWidget {
  final DuoExercise ex;
  final bool correct;
  final DuoProgress progress;
  final TranslatedExercise translated;
  final bool isLast;
  final VoidCallback onContinue;
  final VoidCallback onRetry;

  const LessonFeedbackBar({
    super.key,
    required this.ex,
    required this.correct,
    required this.progress,
    required this.translated,
    required this.isLast,
    required this.onContinue,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final color = correct ? JLColors.mint : JLColors.coral;
    final dark = correct ? JLColors.mintDark : JLColors.coralDark;
    return JLAnswerFeedback(
      correct: correct,
      child: Container(
        width: double.infinity,
        color: color,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // The mascot reacts (Duolingo video study,
                    // 2026-12-08): cheering on a right answer,
                    // encouraging on a wrong one — not just a color.
                    JLMascotReaction(correct: correct, size: 44),
                    const SizedBox(height: 10),
                    Row(children: [
                      Icon(
                        correct ? Icons.check_circle : Icons.cancel,
                        color: Colors.white,
                        size: 28,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          correct ? 'Correct! +2 XP' : 'Not quite. −1 heart',
                          style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 20,
                              color: Colors.white),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 4),
                    Text(translated.explanation,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 15, height: 1.4)),
                    if (!correct &&
                        ex.correctIndex != null &&
                        ex.options.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Correct answer: ${translated.options[ex.correctIndex!]}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                    if (!correct && ex.type == DuoExerciseType.wordOrder)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Correct order: ${translated.correctOrderText}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                    const SizedBox(height: 12),
                    JLBarButton(
                      label: correct
                          ? (isLast ? 'See result' : 'Continue')
                          : 'Try again',
                      color: dark,
                      onPressed: correct ? onContinue : onRetry,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lesson-complete screen. This is where the celebration unboxing
/// (V-21) lands next — in this small file, not in the player.
class LessonCompleteScreen extends StatelessWidget {
  final DuoLessonData lesson;
  final DuoProgress progress;
  final AppState state;
  final VoidCallback onExit;

  const LessonCompleteScreen({
    super.key,
    required this.lesson,
    required this.progress,
    required this.state,
    required this.onExit,
  });

  @override
  Widget build(BuildContext context) {
    final d = lesson;
    final p = progress;
    final s = state;
    return Scaffold(
      appBar: JLAppBar(title: d.title, onBack: onExit),
      body: SafeArea(
        child: JLPage(
          child: JLScrollColumn(
            children: [
              const Center(child: JLCelebration(xp: AppState.lessonCompletionXp, title: 'Lesson complete — you can now order a drink.')),
              const SizedBox(height: 12),
              // The mascot cheers the learner on (Duolingo video
              // study, 2026-12-08): a good finish is celebrated,
              // not just ticked off.
              const Center(child: JLMascotReaction(correct: true, size: 64)),
              const SizedBox(height: 16),
              Text('Correct: ${p.correctCount} / ${d.exercises.length}', style: TextStyle(fontSize: jlFont(context, 24), fontWeight: FontWeight.w900)),
              // Finish screen stats, as in the video: hearts left
              // and points gained.
              Text('Hearts left: ${p.hearts} / ${DuoProgress.maxHearts}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: JLColors.redDark)),
              const Text('Points gained: +${AppState.lessonCompletionXp} XP — once per lesson', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: JLColors.amberDark)),
              Text('Exercise score in this try: ${p.xp} XP (${p.correctCount} correct)', style: const TextStyle(fontSize: 15, color: JLColors.muted)),
              const SizedBox(height: 8),
              JLCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('You can now…',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(d.goal,
                          style: const TextStyle(fontSize: 16, height: 1.5)),
                    ]),
              ),
              const SizedBox(height: 8),
              Text('Progress: ${s.xp} XP • ${s.completedDuoLessons.length} / ${s.duoLessons.length} lessons finished', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              Text(
                p.correctCount == d.exercises.length
                    ? 'Excellent! You can now order a drink.'
                    : (p.correctCount >= 8 ? 'Good! Review the words you missed tomorrow.' : 'Good try! Listen to the dialogue again, then try again.'),
                style: const TextStyle(fontSize: 16, height: 1.5),
              ),
              const SizedBox(height: 8),
              Text('Daily goal: ${AppState.lessonCompletionXp} / ${d.dailyGoalXp} XP today from this lesson.', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              JLPrimaryButton(label: 'Finish lesson — back to Home', onPressed: () { jlTapFeedback(); onExit(); }),
            ],
          ),
        ),
      ),
    );
  }
}

/// Out-of-hearts recovery screen — a recovery state, not player
/// logic. At 0 hearts a pop-up appears: the learner can refill
/// hearts for 10 points, replay a finished lesson to practise,
/// retry this lesson for free, or go back home. Hearts are a
/// practice gate here, not a paywall: there is no Pro subscription
/// and no unlimited hearts.
class OutOfHeartsScreen extends StatelessWidget {
  final DuoLessonData lesson;
  final DuoProgress progress;
  final AppState state;
  final VoidCallback onRetryLesson;
  final VoidCallback onExit;

  const OutOfHeartsScreen({
    super.key,
    required this.lesson,
    required this.progress,
    required this.state,
    required this.onRetryLesson,
    required this.onExit,
  });

  @override
  Widget build(BuildContext context) {
    final d = lesson;
    final p = progress;
    final s = state;
    final canRefill = s.xp >= AppState.heartRefillCost;
    return Scaffold(
      appBar: JLAppBar(title: d.title, onBack: onExit),
      body: SafeArea(
        child: JLPage(
          child: JLScrollColumn(
            children: [
              JLRecoveryCard(
                title: 'Out of hearts.',
                whatHappened:
                    'You used all 5 hearts in this lesson. That happens — try the lesson again.',
                fixLabel: 'Try again',
                onFix: onRetryLesson,
                altLabel: 'Back to Home',
                onAlt: onExit,
              ),
              const SizedBox(height: 12),
              Text(
                'You earned ${p.xp} XP in this try. Your streak, XP and words are safe — nothing was lost.',
                style: const TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(height: 16),
              JLPrimaryButton(
                label: canRefill
                    ? 'Refill hearts — ${AppState.heartRefillCost} XP'
                    : 'Refill hearts — ${AppState.heartRefillCost} XP (you have ${s.xp} XP)',
                onPressed: canRefill
                    ? () {
                        if (s.refillHeartsWithPoints()) onRetryLesson();
                      }
                    : null,
              ),
              const SizedBox(height: 12),
              JLSecondaryButton(
                label: 'Practice a finished lesson',
                onPressed: onExit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
