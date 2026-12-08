import 'dart:async';
import 'package:flutter/material.dart';
import '../main.dart';
import '../services/app_state.dart';
import '../services/lesson_session.dart';
import '../models/duo_exercise.dart';
import '../models/lesson.dart';
import '../widgets/exercise_views.dart';
import '../widgets/lesson_feedback.dart';

/// Duolingo-style Lesson Player — one small exercise at a time.
///
/// Layout, like real Duolingo: X close button + green progress bar +
/// hearts + XP at the top; big question text; a big round speaker
/// button to hear the sentence; answer choices as big rounded cards;
/// after answering, a green (correct) or red (wrong) feedback bar is
/// fixed at the bottom with a big CONTINUE button.
///
/// English lessons only (locked 2026-12-07). Translations are French
/// (default) or Malagasy, chosen by the user — never a French track. One lesson = 12 exercises, ~5 minutes:
/// listen → translate → match → fill → translate back → listen →
/// grammar choice → match → fill → translate → speak → build the
/// sentence. Instant feedback, 5 hearts, +2 XP per exercise correct
/// on the first try, daily goal 20 XP.
///
/// No Pro subscription (locked 2026-12-07): all 12 exercises are
/// free for every user. There is no gate and no paywall.
///
/// The player is only the shell (Split Plan B): the lesson state
/// lives in [LessonSession], the exercise renderers in
/// [ExerciseView], and the feedback bar / complete / out-of-hearts
/// screens in `lesson_feedback.dart`. `build()` is a pure function
/// of the session + [AppState]: completion is recorded
/// synchronously from [_check], never during build.
class LessonPlayerScreen extends StatefulWidget {
  final AppState state;
  final LessonAudio audio;
  final VoidCallback onExit;
  /// Optional lesson override — used for Exam Prep units, which play
  /// in this same player with their own exercises.
  final DuoLessonData? duoOverride;
  const LessonPlayerScreen({super.key, required this.state, required this.audio, required this.onExit, this.duoOverride});
  @override
  State<LessonPlayerScreen> createState() => _LessonPlayerScreenState();
}

class _LessonPlayerScreenState extends State<LessonPlayerScreen> {
  final LessonSession _session = LessonSession();

  AppState get s => widget.state;
  Lesson? get lesson => s.lesson;
  DuoLessonData? get duo => widget.duoOverride ?? s.duoLesson;

  @override
  void initState() {
    super.initState();
    s.addListener(_onStateChanged);
    final d = duo;
    if (d != null) _session.ensureProgress(d);
  }

  @override
  void didUpdateWidget(LessonPlayerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final d = duo;
    if (d != null) _session.ensureProgress(d);
  }

  @override
  void dispose() {
    s.removeListener(_onStateChanged);
    unawaited(widget.audio.stop());
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  void _check(DuoExercise ex, bool correctFirstTry) {
    bool justCompleted = false;
    setState(() {
      justCompleted = _session.check(ex, correctFirstTry);
    });
    // Completion is recorded once, synchronously, from the event
    // handler — never as a side effect of rendering the complete
    // screen (review F-4). `completeDuoLesson` awards +15 XP once
    // per lesson; replays award 0.
    if (justCompleted) {
      final d = duo;
      if (d != null) {
        s.completeDuoLesson(AppState.lessonCompletionXp,
            _session.progress!.correctCount, d.exercises.length);
      }
    }
  }

  void _continue() {
    setState(() => _session.continueLesson());
  }

  /// Wrong answer: retry the SAME question (see [LessonSession.
  /// retryCurrent]).
  void _retryCurrent() {
    setState(() => _session.retryCurrent());
  }

  Future<void> _confirmExit(BuildContext context) async {
    final quit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quit this lesson?'),
        content: const Text(
            'Your progress in this lesson will be lost. Your XP, streak and finished lessons are safe.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Keep learning')),
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Quit lesson',
                  style: TextStyle(color: JLColors.coralDark))),
        ],
      ),
    );
    if (quit == true) widget.onExit();
  }

  void _retryLesson() {
    setState(() => _session.retryLesson());
  }

  Widget _translationToggle() => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(children: [
          const Text('Translation: ', style: TextStyle(fontWeight: FontWeight.w700)),
          Expanded(
            child: s.useMalagasy
                ? JLSecondaryButton(label: 'French', onPressed: () => s.chooseTranslationLang('french'))
                : const JLPrimaryButton(label: 'French ✓', onPressed: null),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: s.useMalagasy
                ? const JLPrimaryButton(label: 'Malagasy ✓', onPressed: null)
                : JLSecondaryButton(label: 'Malagasy', onPressed: () => s.chooseTranslationLang('malagasy')),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final l = lesson;
    final d = duo;
    if (l == null || d == null) {
      return Scaffold(
        appBar: JLAppBar(title: 'Lesson', onBack: widget.onExit),
        body: SafeArea(
          child: JLPage(
            child: JLScrollColumn(
              children: [
                JLRecoveryCard(
                  title: 'This lesson is being checked.',
                  whatHappened:
                      'The lesson didn\'t load. This can happen when the lesson file is being updated.',
                  fixLabel: 'Try again',
                  onFix: () => s.loadLesson(),
                  altLabel: 'Go to Review',
                  onAlt: widget.onExit,
                ),
                const SizedBox(height: 12),
                const Text(
                  'If it keeps failing, restart the app — your progress is saved on this phone.',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final p = _session.ensureProgress(d);
    final total = d.exercises.length;

    if (p.isFailed) {
      return OutOfHeartsScreen(
        lesson: d,
        progress: p,
        state: s,
        onRetryLesson: _retryLesson,
        onExit: widget.onExit,
      );
    }
    if (p.isComplete) {
      return LessonCompleteScreen(
        lesson: d,
        progress: p,
        state: s,
        onExit: widget.onExit,
      );
    }

    final ex = d.exercises[p.index];
    final style = styleForExerciseType(ex.type);
    return Scaffold(
      // Duolingo-style feedback bar, fixed at the bottom after answering.
      bottomNavigationBar: _session.answered
          ? LessonFeedbackBar(
              ex: ex,
              correct: _session.wasCorrect,
              progress: p,
              translated: TranslatedExercise(ex, s.useMalagasy),
              isLast: p.index >= d.exercises.length,
              onContinue: _continue,
              onRetry: _retryCurrent,
            )
          : null,
      body: SafeArea(
        child: JLPage(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Top bar: X to quit + green progress bar + hearts + XP.
              Row(children: [
                IconButton(
                  icon: const Icon(Icons.close, color: JLColors.muted),
                  onPressed: () => _confirmExit(context),
                  tooltip: 'Quit lesson',
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: p.index / total,
                      minHeight: 16,
                      // Grey bar, like the Duolingo lesson screen in
                      // the video study (2026-12-08); the green fill
                      // is the progress.
                      backgroundColor: JLColors.line,
                      color: JLColors.green,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(Icons.favorite, color: JLColors.red, size: 22),
                // Raroque L3: the count pops when it changes, so the
                // learner feels the heart / XP change happening.
                JLCountLabel(value: ' ${p.hearts}', color: JLColors.red),
                const SizedBox(width: 8),
                // Points are a lightning bolt (Duolingo video study).
                const Icon(Icons.bolt, color: JLColors.gold, size: 22),
                JLCountLabel(value: ' ${p.xp} XP', color: JLColors.goldDark),
              ]),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: style.tint, borderRadius: BorderRadius.circular(20)),
                child: Text('Exercise ${p.index + 1} of $total — ${style.label}', style: TextStyle(color: style.color, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 4),
              Text('Goal: ${d.goal}', style: const TextStyle(fontSize: 15)),
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('All lessons free • 12 exercises', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              _translationToggle(),
              if (widget.audio.audioError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: JLCard(
                    tint: JLColors.redLight,
                    borderColor: JLColors.red,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.audio.audioError!,
                            style: const TextStyle(
                                color: JLColors.redDark,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        const Text(
                          'Your progress is safe — nothing was lost. The lesson still works without sound.',
                          style: TextStyle(fontSize: 14),
                        ),
                        const SizedBox(height: 8),
                        JLSecondaryButton(
                          label: 'Try the sound again',
                          onPressed: () => widget.audio
                              .play(ex.audioText ?? ex.prompt),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              JLStepTransition(
                stepKey: p.index,
                child: ExerciseView(
                  ex: ex,
                  session: _session,
                  audio: widget.audio,
                  useMalagasy: s.useMalagasy,
                  update: setState,
                  onCheck: _check,
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
