import 'package:flutter/material.dart';
import '../main.dart';
import '../models/duo_exercise.dart';
import '../services/lesson_session.dart';
import '../services/voice.dart';
import 'premium.dart';

/// One style entry per exercise type (review F-5): the label, the
/// bright colour and the tint live in one table, replacing the
/// three parallel `_typeLabel` / `_typeColor` / `_typeTint`
/// switches. Adding a ninth exercise type is one table row plus
/// its renderer — a missed row fails loudly at lookup time.
class ExerciseTypeStyle {
  final String label;
  final Color color;
  final Color tint;
  const ExerciseTypeStyle(
      {required this.label, required this.color, required this.tint});
}

const Map<DuoExerciseType, ExerciseTypeStyle> exerciseTypeStyles = {
  DuoExerciseType.listenChoose: ExerciseTypeStyle(
      label: 'Listen and choose',
      color: JLColors.blueDark,
      tint: JLColors.blueLight),
  DuoExerciseType.translateEnFr: ExerciseTypeStyle(
      label: 'Translate to French',
      color: JLColors.greenDark,
      tint: JLColors.greenTint),
  DuoExerciseType.translateFrEn: ExerciseTypeStyle(
      label: 'Translate to English',
      color: JLColors.purpleDark,
      tint: JLColors.purpleLight),
  DuoExerciseType.match: ExerciseTypeStyle(
      label: 'Match the pairs',
      color: JLColors.orangeDark,
      tint: JLColors.orangeLight),
  DuoExerciseType.fillBlank: ExerciseTypeStyle(
      label: 'Fill in the missing word',
      color: JLColors.pinkDark,
      tint: JLColors.pinkLight),
  DuoExerciseType.chooseSentence: ExerciseTypeStyle(
      label: 'Choose the correct sentence',
      color: JLColors.goldDark,
      tint: JLColors.goldLight),
  DuoExerciseType.speak: ExerciseTypeStyle(
      label: 'Speak — listen and repeat',
      color: JLColors.redDark,
      tint: JLColors.redLight),
  DuoExerciseType.wordOrder: ExerciseTypeStyle(
      label: 'Build the sentence',
      color: JLColors.blueDark,
      tint: JLColors.blueLight),
};

ExerciseTypeStyle styleForExerciseType(DuoExerciseType type) =>
    exerciseTypeStyles[type]!;

/// Translation view of one exercise (review F-5): built once per
/// exercise, it resolves the French/Malagasy choice in one place.
/// Renderers consume this adapter and never read `useMalagasy`
/// directly — a change to "how Malagasy is chosen" is one edit.
class TranslatedExercise {
  final DuoExercise ex;
  final bool useMalagasy;
  const TranslatedExercise(this.ex, this.useMalagasy);

  /// The prompt. For translate_en_fr the prompt is the English
  /// sentence itself, so it stays English and only the options
  /// switch to Malagasy. For every other type the prompt switches
  /// to its Malagasy version.
  String get prompt {
    if (ex.type == DuoExerciseType.translateEnFr) return ex.prompt;
    return useMalagasy ? ex.promptMg : ex.prompt;
  }

  /// The options, silently falling back to French when the
  /// Malagasy list does not match one-for-one (validated data
  /// always matches; the fallback keeps a bad file playable).
  List<String> get options =>
      useMalagasy && ex.optionsMg.length == ex.options.length
          ? ex.optionsMg
          : ex.options;

  String get explanation =>
      useMalagasy ? ex.explanationMg : ex.explanation;

  /// The fill-in-the-blank sentence, with the blank shown wide.
  String get sentence {
    final raw = useMalagasy
        ? (ex.sentenceMg ?? ex.sentence ?? '')
        : (ex.sentence ?? '');
    return raw.replaceAll('___', '_____');
  }

  /// The right-column value of one match pair in the chosen
  /// translation language.
  String rightValue(DuoPair pair) => useMalagasy ? pair.mg : pair.fr;

  /// A word-bank word with its Malagasy gloss, when chosen.
  String wordLabel(String word, int index) =>
      useMalagasy && index < ex.wordsMg.length
          ? '$word (${ex.wordsMg[index]})'
          : word;

  /// The correct word order as a sentence, in the chosen language.
  String get correctOrderText => useMalagasy && ex.correctMg != null
      ? ex.correctMg!
      : ex.correctOrder.join(' ');
}

/// Option state for a multiple-choice exercise: blue when picked,
/// green for the right answer and red for a wrong pick (after Check).
JLOptionState optionStateFor({
  required DuoExercise ex,
  required int index,
  required int? selected,
  required bool answered,
}) {
  if (!answered) {
    return selected == index ? JLOptionState.selected : JLOptionState.normal;
  }
  if (index == ex.correctIndex) return JLOptionState.correct;
  if (index == selected) return JLOptionState.wrong;
  return JLOptionState.normal;
}

/// The shared option list + Check button used by the option
/// exercises and the fill-in-the-blank exercise (review F-5):
/// one widget instead of two near-copies.
class ExerciseOptionList extends StatelessWidget {
  final List<String> options;
  final JLOptionState Function(int index) stateFor;
  final ValueChanged<int>? onSelect;
  const ExerciseOptionList(
      {super.key,
      required this.options,
      required this.stateFor,
      required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(options.length, (i) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: JLOptionButton(
              label: options[i],
              state: stateFor(i),
              onPressed: onSelect == null ? null : () => onSelect!(i),
            ),
          )),
    );
  }
}

class ExerciseCheckButton extends StatelessWidget {
  final VoidCallback? onPressed;
  const ExerciseCheckButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return JLPrimaryButton(label: 'Check', onPressed: onPressed);
  }
}

/// One exercise, rendered from the [LessonSession] state.
///
/// The view is stateless: every mutation goes through [update]
/// (the player shell's `setState`) or [onCheck] (the shell's
/// answer handler, which also records lesson completion). Audio
/// plays through [audio]; the translation choice arrives already
/// resolved as [useMalagasy].
class ExerciseView extends StatelessWidget {
  final DuoExercise ex;
  final LessonSession session;
  final LessonAudio audio;
  final bool useMalagasy;
  final void Function(VoidCallback fn) update;
  final void Function(DuoExercise ex, bool correctFirstTry) onCheck;

  const ExerciseView({
    super.key,
    required this.ex,
    required this.session,
    required this.audio,
    required this.useMalagasy,
    required this.update,
    required this.onCheck,
  });

  TranslatedExercise get t => TranslatedExercise(ex, useMalagasy);

  @override
  Widget build(BuildContext context) {
    switch (ex.type) {
      case DuoExerciseType.listenChoose:
        return _optionsExercise(playText: ex.audioText);
      case DuoExerciseType.translateEnFr:
        return _optionsExercise(playText: ex.prompt);
      case DuoExerciseType.translateFrEn:
        return _optionsExercise();
      case DuoExerciseType.chooseSentence:
        return _optionsExercise();
      case DuoExerciseType.fillBlank:
        return _fillBlank();
      case DuoExerciseType.match:
        return _match();
      case DuoExerciseType.speak:
        return _speak();
      case DuoExerciseType.wordOrder:
        return _wordOrder();
    }
  }

  /// Option exercises: listen/translate/choose/fill — pick one,
  /// Check, instant feedback, Continue.
  Widget _optionsExercise({String? playText}) {
    final displayOptions = t.options;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (playText != null) ...[
        Row(children: [
          JLSpeakerButton(
            playing: audio.playingLabel == playText,
            onPressed: () => audio.play(playText),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              audio.playingLabel == playText
                  ? 'Playing…'
                  : 'Tap the speaker to hear it',
              style: const TextStyle(
                  color: JLColors.muted, fontWeight: FontWeight.w700),
            ),
          ),
        ]),
        const SizedBox(height: 16),
      ],
      Text(t.prompt,
          style: const TextStyle(
              fontSize: 24, fontWeight: FontWeight.w900, color: JLColors.ink)),
      const SizedBox(height: 20),
      ExerciseOptionList(
        options: displayOptions,
        stateFor: (i) => optionStateFor(
            ex: ex, index: i, selected: session.selected, answered: session.answered),
        onSelect: session.answered
            ? null
            : (i) {
                jlTapFeedback();
                update(() => session.selected = i);
              },
      ),
      if (!session.answered) ...[
        const SizedBox(height: 4),
        ExerciseCheckButton(
          onPressed: session.selected == null
              ? null
              : () => onCheck(ex, session.selected == ex.correctIndex),
        ),
      ],
    ]);
  }

  Widget _fillBlank() {
    final displayOptions = t.options;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t.prompt,
          style: const TextStyle(
              color: JLColors.muted, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      Text(t.sentence,
          style: const TextStyle(
              fontSize: 24, fontWeight: FontWeight.w900, color: JLColors.ink)),
      const SizedBox(height: 20),
      ExerciseOptionList(
        options: displayOptions,
        stateFor: (i) => optionStateFor(
            ex: ex, index: i, selected: session.selected, answered: session.answered),
        onSelect: session.answered
            ? null
            : (i) {
                jlTapFeedback();
                update(() => session.selected = i);
              },
      ),
      if (!session.answered) ...[
        const SizedBox(height: 4),
        ExerciseCheckButton(
          onPressed: session.selected == null
              ? null
              : () => onCheck(ex, session.selected == ex.correctIndex),
        ),
      ],
    ]);
  }

  Widget _match() {
    // Right column shows French by default, Malagasy when the user
    // chose Malagasy as the translation language. The column is
    // built from the pair objects directly (review F-9) — no
    // round-trip through strings and no `firstWhere` that can
    // throw or silently merge two pairs sharing a translation.
    final rightPairs = [...ex.pairs].reversed.toList();
    final done = session.matched.length == ex.pairs.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t.prompt,
          style: const TextStyle(
              fontSize: 24, fontWeight: FontWeight.w900, color: JLColors.ink)),
      const SizedBox(height: 20),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(
            children: ex.pairs.map((pair) {
              final isMatched = session.matched.containsKey(pair.en);
              final isSelected = session.selectedEn == pair.en;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: JLOptionButton(
                  label: isMatched ? '✓ ${pair.en}' : pair.en,
                  state: isMatched
                      ? JLOptionState.correct
                      : (isSelected
                          ? JLOptionState.selected
                          : JLOptionState.normal),
                  onPressed: session.answered
                      ? null
                      : () {
                          jlTapFeedback();
                          update(() => session.selectedEn =
                              isSelected ? null : pair.en);
                        },
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            children: rightPairs.map((pair) {
              final rightValue = t.rightValue(pair);
              final isMatched = session.matched.containsKey(pair.en);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: JLOptionButton(
                  label: isMatched ? '✓ $rightValue' : rightValue,
                  state: isMatched
                      ? JLOptionState.correct
                      : JLOptionState.normal,
                  onPressed: session.answered || session.selectedEn == null
                      ? null
                      : () {
                          jlTapFeedback();
                          update(() {
                            if (pair.en == session.selectedEn) {
                              session.matched[session.selectedEn!] =
                                  rightValue;
                            } else {
                              session.mistakes++;
                            }
                            session.selectedEn = null;
                          });
                        },
                ),
              );
            }).toList(),
          ),
        ),
      ]),
      if (session.mistakes > 0 && !session.answered)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text('Not a pair — try again. Mistakes: ${session.mistakes}',
              style: const TextStyle(
                  color: Colors.red, fontWeight: FontWeight.w700)),
        ),
      if (!session.answered) ...[
        ExerciseCheckButton(
          onPressed:
              !done ? null : () => onCheck(ex, session.mistakes == 0),
        ),
      ],
    ]);
  }

  Widget _speak() {
    final text = ex.audioText ?? '';
    final index = session.progress!.index;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t.prompt,
          style: const TextStyle(
              fontSize: 24, fontWeight: FontWeight.w900, color: JLColors.ink)),
      const SizedBox(height: 12),
      JLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: JLColors.ink))),
          JLSpeakerButton(
            playing: audio.playingLabel == text,
            onPressed: () => audio.play(text),
            size: 56,
          ),
        ]),
        if (useMalagasy && ex.audioTextMg != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(ex.audioTextMg!,
                style: const TextStyle(color: Colors.grey, fontSize: 15)),
          ),
        const SizedBox(height: 8),
        JLSpeakRecorder(
          counted: session.spokenLines.contains(index),
          onCounted: () => update(() => session.markSpoken(index)),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: session.answered
              ? null
              : () => update(() => session.toggleSpoken(index)),
          child: Text(session.spoken ? 'Done ✓ — tap to undo' : 'I said it',
              style: const TextStyle(
                  color: JLColors.blue, fontWeight: FontWeight.w700)),
        ),
      ])),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () => update(() => session.toggleMicHelp()),
        child: const Text('Microphone not working?',
            style: TextStyle(color: JLColors.blue, fontWeight: FontWeight.w700)),
      ),
      if (session.micHelp) ...[
        JLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Microphone help',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          const Text('1. Open your phone Settings → Apps → JustLanguage → Permissions, and allow Microphone.\n2. Come back here and tap Record again.\n3. If it still does not work, use "I said it" instead — it counts the same.',
              style: TextStyle(fontSize: 15, height: 1.5)),
          const SizedBox(height: 4),
          const Text('Your progress is saved — nothing is lost.',
              style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          JLSecondaryButton(
              label: 'Try again',
              onPressed: () => update(() => session.hideMicHelp())),
        ])),
        const SizedBox(height: 8),
      ],
      if (!session.answered) ...[
        ExerciseCheckButton(
          onPressed: !session.spoken ? null : () => onCheck(ex, true),
        ),
      ],
    ]);
  }

  Widget _wordOrder() {
    final complete = session.built.length == ex.words.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t.prompt,
          style: const TextStyle(
              fontSize: 24, fontWeight: FontWeight.w900, color: JLColors.ink)),
      const SizedBox(height: 20),
      JLCard(
        child: session.built.isEmpty
            ? const Text('Tap the words below, in order.',
                style: TextStyle(color: Colors.grey))
            : Wrap(
                spacing: 8,
                runSpacing: 8,
                children: session.built.asMap().entries.map((e) => ActionChip(
                      backgroundColor: JLColors.greenLight,
                      label: Text(e.value,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: JLColors.greenDark)),
                      onPressed: session.answered
                          ? null
                          : () => update(() => session.built.removeAt(e.key)),
                    )).toList(),
              ),
      ),
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: ex.words.asMap().entries.map((entry) {
          final w = entry.value;
          final used = session.built.contains(w);
          final label = t.wordLabel(w, entry.key);
          return ActionChip(
            backgroundColor: JLColors.blueLight,
            label: Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: JLColors.blueDark)),
            onPressed: session.answered || used
                ? null
                : () {
                    jlTapFeedback();
                    update(() => session.built.add(w));
                  },
          );
        }).toList(),
      ),
      const SizedBox(height: 16),
      if (!session.answered) ...[
        ExerciseCheckButton(
          onPressed: !complete
              ? null
              : () {
                  var correct = session.built.length == ex.correctOrder.length;
                  if (correct) {
                    for (var i = 0; i < session.built.length; i++) {
                      if (session.built[i] != ex.correctOrder[i]) {
                        correct = false;
                      }
                    }
                  }
                  onCheck(ex, correct);
                },
        ),
      ],
    ]);
  }
}
