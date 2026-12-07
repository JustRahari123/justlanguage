import 'dart:async';
import 'package:flutter/material.dart';
import '../main.dart';
import '../services/app_state.dart';
import '../models/duo_exercise.dart';
import '../models/lesson.dart';

/// Duolingo-style Lesson Player — one small exercise at a time.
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
  DuoProgress? _progress;
  int? _selected;
  bool _answered = false;
  bool _wasCorrect = false;
  int _mistakes = 0;
  String? _selectedEn;
  final Map<String, String> _matched = {};
  final List<String> _built = [];
  bool _spoken = false;
  bool _finishRecorded = false;
  bool _micHelp = false;
  final Set<int> _spokenLines = {};

  AppState get s => widget.state;
  Lesson? get lesson => s.lesson;
  DuoLessonData? get duo => widget.duoOverride ?? s.duoLesson;

  DuoProgress _ensureProgress(DuoLessonData d) {
    _progress ??= DuoProgress(
      total: d.exercises.length,
      startingHearts: d.startingHearts,
      xpPerExercise: d.xpPerExercise,
    );
    return _progress!;
  }

  @override
  void initState() {
    super.initState();
    s.addListener(_onStateChanged);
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

  void _resetAnswer() {
    _selected = null;
    _answered = false;
    _wasCorrect = false;
    _mistakes = 0;
    _selectedEn = null;
    _matched.clear();
    _built.clear();
    _spoken = false;
  }

  // No Pro subscription: every user gets all 12 exercises, free.
  int _totalForUser(DuoLessonData d) => d.exercises.length;

  void _check(DuoExercise ex, bool correctFirstTry) {
    final p = _progress!;
    setState(() {
      _answered = true;
      _wasCorrect = correctFirstTry;
      p.record(correctFirstTry);
    });
  }

  void _continue() {
    setState(() => _resetAnswer());
  }

  void _retryLesson() {
    setState(() {
      _progress?.reset();
      _resetAnswer();
      _finishRecorded = false;
    });
  }

  String _typeLabel(DuoExerciseType type) => switch (type) {
        DuoExerciseType.listenChoose => 'Listen and choose',
        DuoExerciseType.translateEnFr => 'Translate to French',
        DuoExerciseType.translateFrEn => 'Translate to English',
        DuoExerciseType.match => 'Match the pairs',
        DuoExerciseType.fillBlank => 'Fill in the missing word',
        DuoExerciseType.chooseSentence => 'Choose the correct sentence',
        DuoExerciseType.speak => 'Speak — listen and repeat',
        DuoExerciseType.wordOrder => 'Build the sentence',
      };

  /// Translation-language choice (French default, Malagasy optional).
  /// The English being learned never changes; only the translation
  /// shown changes. For translate_en_fr the prompt is the English
  /// sentence itself, so it stays English and only the options
  /// switch to Malagasy. For translate_fr_en the prompt is the
  /// source sentence, so it switches to its Malagasy version.
  String _promptFor(DuoExercise ex) {
    if (ex.type == DuoExerciseType.translateEnFr) return ex.prompt;
    return s.useMalagasy ? ex.promptMg : ex.prompt;
  }

  List<String> _optionsFor(DuoExercise ex) =>
      s.useMalagasy && ex.optionsMg.length == ex.options.length
          ? ex.optionsMg
          : ex.options;

  String _explanationFor(DuoExercise ex) =>
      s.useMalagasy ? ex.explanationMg : ex.explanation;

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
    final p = _ensureProgress(d);
    final total = _totalForUser(d);

    // Out of hearts.
    if (p.isFailed) {
      return Scaffold(
        appBar: JLAppBar(title: d.title, onBack: widget.onExit),
        body: SafeArea(
          child: JLPage(
            child: JLScrollColumn(
              children: [
                JLRecoveryCard(
                  title: 'Out of hearts.',
                  whatHappened:
                      'You used all 5 hearts in this lesson. That happens — try the lesson again.',
                  fixLabel: 'Try again',
                  onFix: _retryLesson,
                  altLabel: 'Back to Home',
                  onAlt: widget.onExit,
                ),
                const SizedBox(height: 12),
                Text(
                  'You earned ${p.xp} XP in this try. Your streak, XP and words are safe — nothing was lost.',
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      );
    }
    // Lesson complete.
    if (p.isComplete) {
      if (!_finishRecorded) {
        _finishRecorded = true;
        // Record on the next frame, never during build.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) s.completeDuoLesson(p.xp, p.correctCount, d.exercises.length);
        });
      }
      return Scaffold(
        appBar: JLAppBar(title: d.title, onBack: widget.onExit),
        body: SafeArea(
          child: JLPage(
            child: JLScrollColumn(
              children: [
                Center(child: JLCelebration(xp: p.xp, title: 'Lesson complete — you can now order a drink.')),
                const SizedBox(height: 16),
                Text('Correct: ${p.correctCount} / ${d.exercises.length}', style: TextStyle(fontSize: jlFont(context, 24), fontWeight: FontWeight.w900)),
                Text(
                  p.correctCount == d.exercises.length
                      ? 'Excellent! You can now order a drink.'
                      : (p.correctCount >= 8 ? 'Good! Review the words you missed tomorrow.' : 'Good try! Listen to the dialogue again, then try again.'),
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
                const SizedBox(height: 8),
                Text('Daily goal: ${p.xp} / ${d.dailyGoalXp} XP today from this lesson.', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                JLPrimaryButton(label: 'Finish lesson — back to Home', onPressed: () { jlTapFeedback(); widget.onExit(); }),
              ],
            ),
          ),
        ),
      );
    }

    final ex = d.exercises[p.index];
    return Scaffold(
      appBar: JLAppBar(title: d.title, onBack: widget.onExit),
      body: SafeArea(
        child: JLPage(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: LinearProgressIndicator(
                    value: p.index / total,
                    backgroundColor: const Color(0xFFEEEEEE),
                    color: const Color(0xFF111111),
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(Icons.favorite, color: Colors.red, size: 20),
                Text(' ${p.hearts}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                const SizedBox(width: 12),
                Text('${p.xp} XP', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              ]),
              const SizedBox(height: 8),
              Text('Exercise ${p.index + 1} of $total — ${_typeLabel(ex.type)}', style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w700)),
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
                  child: Text(widget.audio.audioError!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
                ),
              const SizedBox(height: 16),
              JLStepTransition(stepKey: p.index, child: _exercise(ex)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _exercise(DuoExercise ex) {
    switch (ex.type) {
      case DuoExerciseType.listenChoose:
        return _optionsExercise(ex, playText: ex.audioText);
      case DuoExerciseType.translateEnFr:
        return _optionsExercise(ex, playText: ex.prompt);
      case DuoExerciseType.translateFrEn:
        return _optionsExercise(ex);
      case DuoExerciseType.chooseSentence:
        return _optionsExercise(ex);
      case DuoExerciseType.fillBlank:
        return _fillBlank(ex);
      case DuoExerciseType.match:
        return _match(ex);
      case DuoExerciseType.speak:
        return _speak(ex);
      case DuoExerciseType.wordOrder:
        return _wordOrder(ex);
    }
  }

  /// Option exercises: listen/translate/choose/fill — pick one, Check,
  /// instant feedback, Continue.
  Widget _optionsExercise(DuoExercise ex, {String? playText}) {
    final displayOptions = _optionsFor(ex);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (playText != null) ...[
        JLSecondaryButton(
          label: widget.audio.playingLabel == playText ? 'Stop' : 'Hear it',
          onPressed: () => widget.audio.play(playText),
        ),
        const SizedBox(height: 12),
      ],
      Text(_promptFor(ex), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      ...List.generate(displayOptions.length, (i) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _selected == i
                ? JLPrimaryButton(label: displayOptions[i], onPressed: _answered ? null : () => setState(() => _selected = i))
                : JLSecondaryButton(label: displayOptions[i], onPressed: _answered ? null : () { jlTapFeedback(); setState(() => _selected = i); }),
          )),
      if (!_answered) ...[
        const SizedBox(height: 4),
        JLPrimaryButton(
          label: 'Check',
          onPressed: _selected == null ? null : () => _check(ex, _selected == ex.correctIndex),
        ),
      ] else
        _feedback(ex, _wasCorrect),
    ]);
  }

  Widget _fillBlank(DuoExercise ex) {
    final sentence = s.useMalagasy ? (ex.sentenceMg ?? ex.sentence ?? '') : (ex.sentence ?? '');
    final shown = sentence.replaceAll('___', '_____');
    final displayOptions = _optionsFor(ex);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_promptFor(ex), style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      Text(shown, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      ...List.generate(displayOptions.length, (i) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _selected == i
                ? JLPrimaryButton(label: displayOptions[i], onPressed: _answered ? null : () => setState(() => _selected = i))
                : JLSecondaryButton(label: displayOptions[i], onPressed: _answered ? null : () { jlTapFeedback(); setState(() => _selected = i); }),
          )),
      if (!_answered) ...[
        const SizedBox(height: 4),
        JLPrimaryButton(
          label: 'Check',
          onPressed: _selected == null ? null : () => _check(ex, _selected == ex.correctIndex),
        ),
      ] else
        _feedback(ex, _wasCorrect),
    ]);
  }

  Widget _match(DuoExercise ex) {
    // Right column shows French by default, Malagasy when the user
    // chose Malagasy as the translation language.
    final rightValues = [...ex.pairs.map((p) => s.useMalagasy ? p.mg : p.fr)].reversed.toList();
    final done = _matched.length == ex.pairs.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_promptFor(ex), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(
            children: ex.pairs.map((pair) {
              final isMatched = _matched.containsKey(pair.en);
              final isSelected = _selectedEn == pair.en;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SizedBox(
                  width: double.infinity,
                  child: isMatched
                      ? JLPrimaryButton(label: '✓ ${pair.en}', onPressed: null)
                      : (isSelected
                          ? JLPrimaryButton(label: pair.en, onPressed: _answered ? null : () => setState(() => _selectedEn = null))
                          : JLSecondaryButton(label: pair.en, onPressed: _answered ? null : () { jlTapFeedback(); setState(() => _selectedEn = pair.en); }))),
              );
            }).toList(),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            children: rightValues.map((rightValue) {
              final en = ex.pairs
                  .firstWhere((p) => (s.useMalagasy ? p.mg : p.fr) == rightValue)
                  .en;
              final isMatched = _matched.containsKey(en);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SizedBox(
                  width: double.infinity,
                  child: isMatched
                      ? JLPrimaryButton(label: '✓ $rightValue', onPressed: null)
                      : JLSecondaryButton(
                          label: rightValue,
                          onPressed: _answered || _selectedEn == null
                              ? null
                              : () {
                                  jlTapFeedback();
                                  setState(() {
                                    if (ex.pairs.any((p) =>
                                        p.en == _selectedEn &&
                                        (s.useMalagasy ? p.mg : p.fr) == rightValue)) {
                                      _matched[_selectedEn!] = rightValue;
                                    } else {
                                      _mistakes++;
                                    }
                                    _selectedEn = null;
                                  });
                                },
                        ),
                ),
              );
            }).toList(),
          ),
        ),
      ]),
      if (_mistakes > 0 && !_answered)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text('Not a pair — try again. Mistakes: $_mistakes', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
        ),
      if (!_answered) ...[
        JLPrimaryButton(
          label: 'Check',
          onPressed: !done ? null : () => _check(ex, _mistakes == 0),
        ),
      ] else
        _feedback(ex, _wasCorrect),
    ]);
  }

  Widget _speak(DuoExercise ex) {
    final text = ex.audioText ?? '';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_promptFor(ex), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 12),
      JLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
          IconButton(icon: Icon(widget.audio.playingLabel == text ? Icons.stop : Icons.play_arrow), onPressed: () => widget.audio.play(text)),
        ]),
        if (s.useMalagasy && ex.audioTextMg != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(ex.audioTextMg!, style: const TextStyle(color: Colors.grey, fontSize: 15)),
          ),
        const SizedBox(height: 8),
        JLSpeakRecorder(
          counted: _spokenLines.contains(_progress!.index),
          onCounted: () => setState(() {
            _spokenLines.add(_progress!.index);
            _spoken = true;
          }),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _answered
              ? null
              : () => setState(() {
                    _spoken = !_spoken;
                    if (_spoken) {
                      _spokenLines.add(_progress!.index);
                    } else {
                      _spokenLines.remove(_progress!.index);
                    }
                  }),
          child: Text(_spoken ? 'Done ✓ — tap to undo' : 'I said it', style: const TextStyle(color: Color(0xFF111111), fontWeight: FontWeight.w700)),
        ),
      ])),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () => setState(() => _micHelp = !_micHelp),
        child: const Text('Microphone not working?', style: TextStyle(color: Color(0xFF111111), fontWeight: FontWeight.w700)),
      ),
      if (_micHelp) ...[
        JLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Microphone help', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          const Text('1. Open your phone Settings → Apps → JustLanguage → Permissions, and allow Microphone.\n2. Come back here and tap Record again.\n3. If it still does not work, use "I said it" instead — it counts the same.', style: TextStyle(fontSize: 15, height: 1.5)),
          const SizedBox(height: 4),
          const Text('Your progress is saved — nothing is lost.', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          JLSecondaryButton(label: 'Try again', onPressed: () => setState(() => _micHelp = false)),
        ])),
        const SizedBox(height: 8),
      ],
      if (!_answered) ...[
        JLPrimaryButton(
          label: 'Check',
          onPressed: !_spoken ? null : () => _check(ex, true),
        ),
      ] else
        _feedback(ex, true),
    ]);
  }

  Widget _wordOrder(DuoExercise ex) {
    final complete = _built.length == ex.words.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_promptFor(ex), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      JLCard(
        child: _built.isEmpty
            ? const Text('Tap the words below, in order.', style: TextStyle(color: Colors.grey))
            : Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _built.asMap().entries.map((e) => ActionChip(
                      label: Text(e.value, style: const TextStyle(fontWeight: FontWeight.w700)),
                      onPressed: _answered ? null : () => setState(() => _built.removeAt(e.key)),
                    )).toList(),
              ),
      ),
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: ex.words.asMap().entries.map((entry) {
          final w = entry.value;
          final used = _built.contains(w);
          // With Malagasy chosen, each word shows its Malagasy gloss.
          final label = s.useMalagasy && entry.key < ex.wordsMg.length
              ? '$w (${ex.wordsMg[entry.key]})'
              : w;
          return ActionChip(
            label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
            onPressed: _answered || used ? null : () { jlTapFeedback(); setState(() => _built.add(w)); },
          );
        }).toList(),
      ),
      const SizedBox(height: 16),
      if (!_answered) ...[
        JLPrimaryButton(
          label: 'Check',
          onPressed: !complete
              ? null
              : () {
                  var correct = _built.length == ex.correctOrder.length;
                  if (correct) {
                    for (var i = 0; i < _built.length; i++) {
                      if (_built[i] != ex.correctOrder[i]) correct = false;
                    }
                  }
                  _check(ex, correct);
                },
        ),
      ] else
        _feedback(ex, _wasCorrect),
    ]);
  }

  Widget _feedback(DuoExercise ex, bool correct) {
    final p = _progress!;
    final isLast = p.index >= duo!.exercises.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 12),
      JLAnswerFeedback(
        correct: correct,
        child: JLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            correct ? 'Correct! +2 XP' : 'Not quite. −1 heart',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
          const SizedBox(height: 4),
          Text(_explanationFor(ex)),
          if (!correct && ex.correctIndex != null && ex.options.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Correct answer: ${_optionsFor(ex)[ex.correctIndex!]}', style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          if (!correct && ex.type == DuoExerciseType.wordOrder)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Correct order: ${s.useMalagasy && ex.correctMg != null ? ex.correctMg! : ex.correctOrder.join(' ')}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
        ])),
      ),
      const SizedBox(height: 12),
      JLPrimaryButton(label: isLast ? 'See result' : 'Continue', onPressed: _continue),
    ]);
  }
}
