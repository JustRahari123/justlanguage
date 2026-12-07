import 'dart:async';
import 'package:flutter/material.dart';
import '../main.dart';
import '../services/app_state.dart';
import '../models/lesson.dart';
import '../widgets/illustrations.dart';

/// Lesson Player — Listen > Words (1–3 FREE, then Pro Gate) >
/// Words 4–8 / Grammar / Speak / Quiz (PRO ONLY).
/// If Pro is bought mid-teaser, the same lesson continues from word 4.
class LessonPlayerScreen extends StatefulWidget {
  final AppState state;
  final LessonAudio audio;
  final VoidCallback onExit;
  const LessonPlayerScreen({super.key, required this.state, required this.audio, required this.onExit});
  @override
  State<LessonPlayerScreen> createState() => _LessonPlayerScreenState();
}

class _LessonPlayerScreenState extends State<LessonPlayerScreen> {
  int step = 0; // 0 Listen, 1 Words, 2 Grammar, 3 Speak, 4 Quiz
  int wordIndex = 0;
  int quizIndex = 0;
  int quizScore = 0;
  int? quizSelected;
  bool showQuizAnswer = false;
  bool quizDone = false;
  bool teaserFinished = false;
  final Set<int> spoken = {};

  AppState get s => widget.state;
  Lesson? get lesson => s.lesson;
  bool micHelp = false;

  void nextStep() => setState(() => step++);

  @override
  void initState() {
    super.initState();
    // Tim Gabe — service recovery: "Try again" reloads the lesson, and
    // this screen rebuilds when the load finishes (or fails again).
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

  @override
  Widget build(BuildContext context) {
    final l = lesson;
    if (l == null) {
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
    final titles = ['1. Listen', '2. Learn words', '3. Grammar', '4. Speak', '5. Quiz'];
    return Scaffold(
      appBar: JLAppBar(title: l.title, onBack: widget.onExit),
      body: SafeArea(
        child: JLPage(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Step ${step + 1} of 5 — ${titles[step]}', style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w700)),
              LinearProgressIndicator(value: (step + 1) / 5, backgroundColor: const Color(0xFFEEEEEE), color: const Color(0xFF111111)),
              const SizedBox(height: 8),
              Text('Goal: ${l.goal}', style: const TextStyle(fontSize: 15)),
              // Tim Gabe — cohesion: the SAME limit badge as Home, Pro
              // Gate, Profile and the paywall. Same words, same refresh.
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: JLLimitBadge(isPro: s.isPro, wordsDone: s.isPro ? 8 : 3),
              ),
              const SizedBox(height: 16),
              JLStepTransition(stepKey: step, child: _currentStep(l)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _currentStep(Lesson l) {
    if (step == 0) return _listen(l);
    if (step == 1) return _words(l);
    if (step == 2) return _grammar(l);
    if (step == 3) return _speak(l);
    return _quiz(l);
  }

  Widget _listen(Lesson l) {
    final audio = widget.audio;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Listen to the dialogue', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      const Text('First slow, then normal. Tap a line to hear it.', style: TextStyle(color: Colors.grey)),
      if (audio.audioError != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(audio.audioError!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700))),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: JLPrimaryButton(label: audio.slow ? 'Speed: Slow (0.5x) — tap to change' : 'Speed: Normal (1.0x) — tap to change', onPressed: audio.toggleSpeed)),
      ]),
      const SizedBox(height: 8),
      JLSecondaryButton(label: audio.playingLabel == 'dialogue' ? 'Stop dialogue' : 'Play full dialogue', onPressed: () => audio.playDialogue(l.dialogue.map((d) => d.en).toList())),
      const SizedBox(height: 16),
      ...l.dialogue.map((d) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: JLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [CircleAvatar(backgroundColor: const Color(0xFF111111), child: Text(d.speaker[0], style: const TextStyle(color: Colors.white))), const SizedBox(width: 8), Expanded(child: Text('${d.speaker} • ${d.role}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800))), IconButton(icon: Icon(audio.playingLabel == d.en ? Icons.stop : Icons.play_arrow), onPressed: () => audio.play(d.en))]),
              const SizedBox(height: 6),
              Text(d.en, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              Text(d.fr, style: const TextStyle(fontSize: 15)),
              Text(d.mg, style: const TextStyle(fontSize: 15, color: Colors.grey)),
              if (audio.playingLabel == d.en) const Padding(padding: EdgeInsets.only(top: 4), child: Text('Playing…', style: TextStyle(fontSize: 12, color: Colors.grey))),
            ])),
          )),
      const SizedBox(height: 8),
      JLPrimaryButton(label: 'Continue to words', onPressed: nextStep),
    ]);
  }

  Widget _words(Lesson l) {
    // Free: words 0-2 only. After word 3 the Pro Gate appears.
    // The gate also shows right after a Pro purchase ("Pro unlocked!"),
    // so the payment result is a real screen, not just a snackbar.
    if (teaserFinished) return _proGate(l);
    final visible = s.isPro ? l.words : l.freeWords;
    if (wordIndex >= visible.length) {
      if (!s.isPro) return _proGate(l);
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('You learned all 8 words.', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        const SizedBox(height: 16),
        JLPrimaryButton(label: 'Continue to grammar', onPressed: nextStep),
      ]);
    }
    final w = visible[wordIndex];
    final isLastFree = !s.isPro && wordIndex == 2;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Word ${wordIndex + 1} of ${visible.length}${s.isPro ? ' (all 8 words)' : ' (free: 3 words)'}', style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      JLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(w.word, style: TextStyle(fontSize: jlFont(context, 28), fontWeight: FontWeight.w900)),
        Text('${w.pronunciation}  •  ${w.fr}  •  ${w.mg}', style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 8),
        Text('Example: ${w.exampleEn}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        Text(w.exampleFr),
        Text(w.exampleMg, style: const TextStyle(color: Colors.grey)),
        const SizedBox(height: 12),
        JLSecondaryButton(label: widget.audio.playingLabel == w.word ? 'Playing…' : 'Hear this word', onPressed: () => widget.audio.playWord(w.word, w.exampleEn)),
      ])),
      const SizedBox(height: 16),
      JLPrimaryButton(
        label: isLastFree ? 'Finish free teaser' : (wordIndex == visible.length - 1 ? 'Finish words' : 'Next word'),
        onPressed: () {
          if (isLastFree) {
            s.completeTeaser();
            setState(() => teaserFinished = true);
          } else {
            setState(() => wordIndex++);
          }
        },
      ),
      if (isLastFree) ...[
        const SizedBox(height: 12),
        const Text('After this word, the free teaser ends and Pro Gate appears.', style: TextStyle(color: Colors.grey)),
      ],
    ]);
  }

  Widget _proGate(Lesson l) {
    if (s.isPro) {
      // Pro bought mid-teaser: continue the SAME lesson from word 4.
      // No setState() during build — the user taps to continue.
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Pro unlocked!', style: TextStyle(fontSize: jlFont(context, 24), fontWeight: FontWeight.w900)),
        const Text('Continue this same lesson from word 4 — no restart.', style: TextStyle(fontSize: 16, height: 1.5)),
        const SizedBox(height: 16),
        JLPrimaryButton(label: 'Continue from word 4', onPressed: () => setState(() { teaserFinished = false; wordIndex = 3; })),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Center(child: JLCap(size: 72)),
      const SizedBox(height: 12),
      Text('You finished the free teaser.', style: TextStyle(fontSize: jlFont(context, 24), fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      // Tim Gabe — cohesion: the same badge as Home and the Lesson
      // Player, so the limit is never a surprise in a new wording.
      const JLLimitBadge(isPro: false, wordsDone: 3),
      const SizedBox(height: 8),
      const Text('You heard the dialogue and learned 3 words: coffee, please, would like.', style: TextStyle(fontSize: 16, height: 1.5)),
      const SizedBox(height: 8),
      const Text('Unlock Pro to continue this same lesson — words 4–8, grammar, speaking, and the full quiz. No restart.', style: TextStyle(fontSize: 16, height: 1.5, fontWeight: FontWeight.w700)),
      const SizedBox(height: 16),
      JLPrimaryButton(label: 'Unlock Pro', onPressed: () async {
        // After paying, the sheet already unlocked Pro (unlockProMock
        // notifies, this screen rebuilds) and the gate shows its
        // "Pro unlocked!" branch — the player does NOT jump straight to
        // word 4, so the payment result is seen, not just a snackbar.
        await showProSheet(context, s);
      }),
      const SizedBox(height: 12),
      JLSecondaryButton(label: 'Back to Home', onPressed: widget.onExit),
    ]);
  }

  Widget _grammar(Lesson l) {
    if (!s.isPro) return _proGate(l);
    final g = l.grammar;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('1 grammar rule only', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      JLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(g.rule, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Text(g.explanationEn, style: const TextStyle(fontSize: 16, height: 1.5)),
        Text(g.explanationFr),
        Text(g.explanationMg),
        const SizedBox(height: 12),
        const Text('Examples:', style: TextStyle(fontWeight: FontWeight.w800)),
        ...g.examples.map((e) => Text('• $e', style: const TextStyle(fontSize: 16))),
        const SizedBox(height: 12),
        Text('Common mistake: ${g.commonMistake}', style: const TextStyle(fontWeight: FontWeight.w700)),
      ])),
      const SizedBox(height: 16),
      JLPrimaryButton(label: 'Continue to speaking', onPressed: nextStep),
    ]);
  }

  Widget _speak(Lesson l) {
    if (!s.isPro) return _proGate(l);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Speak — listen and repeat', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      const Text('Listen once. Say it at the same time as the audio. Then say it alone. No score — the goal is to speak.', style: TextStyle(height: 1.5)),
      const SizedBox(height: 12),
      ...l.speakLines.asMap().entries.map((e) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: JLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(e.value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                IconButton(icon: Icon(widget.audio.playingLabel == e.value ? Icons.stop : Icons.play_arrow), onPressed: () => widget.audio.play(e.value)),
              ]),
              const SizedBox(height: 8),
              // Tim Gabe — design theater: the recorder never returns
              // "nothing". Waveform + timer while recording, the attempt
              // stays visible if it is too short, and 3s counts.
              JLSpeakRecorder(
                counted: spoken.contains(e.key),
                onCounted: () => setState(() => spoken.add(e.key)),
              ),
              const SizedBox(height: 8),
              // "I said it" stays as a fallback for a broken mic — and
              // "Done ✓" can be tapped again to take it back (undo).
              TextButton(
                onPressed: () => setState(() {
                  if (spoken.contains(e.key)) {
                    spoken.remove(e.key);
                  } else {
                    spoken.add(e.key);
                  }
                }),
                child: Text(spoken.contains(e.key) ? 'Done ✓ — tap to undo' : 'I said it', style: const TextStyle(color: Color(0xFF111111), fontWeight: FontWeight.w700)),
              ),
            ])),
          )),
      const SizedBox(height: 8),
      // Tim Gabe — service recovery for a denied/broken mic: what to do,
      // in the same screen, with progress preserved.
      TextButton(
        onPressed: () => setState(() => micHelp = !micHelp),
        child: const Text('Microphone not working?', style: TextStyle(color: Color(0xFF111111), fontWeight: FontWeight.w700)),
      ),
      if (micHelp) ...[
        JLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Microphone help', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          const Text('1. Open your phone Settings → Apps → JustLanguage → Permissions, and allow Microphone.\n2. Come back here and tap Record again.\n3. If it still does not work, use "I said it" instead — it counts the same.', style: TextStyle(fontSize: 15, height: 1.5)),
          const SizedBox(height: 4),
          const Text('Your progress is saved — nothing is lost.', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          JLSecondaryButton(label: 'Try again', onPressed: () => setState(() => micHelp = false)),
        ])),
        const SizedBox(height: 8),
      ],
      JLPrimaryButton(label: 'Continue to quiz', onPressed: nextStep),
    ]);
  }

  Widget _quiz(Lesson l) {
    if (!s.isPro) return _proGate(l);
    if (quizDone) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Center(child: JLCelebration(xp: 20, title: 'Lesson complete — you can now order a drink.')),
        const SizedBox(height: 16),
        Text('Quiz result: $quizScore / ${l.quiz.length}', style: TextStyle(fontSize: jlFont(context, 24), fontWeight: FontWeight.w900)),
        Text(quizScore == 5 ? 'Excellent! You can now order a drink.' : (quizScore >= 3 ? 'Good! Review the words you missed tomorrow.' : 'Good try! Listen to the dialogue again, then try again.'), style: const TextStyle(fontSize: 16, height: 1.5)),
        const SizedBox(height: 16),
        JLPrimaryButton(label: 'Finish lesson — back to Home', onPressed: () { jlTapFeedback(); s.completeFullLesson(quizScore); widget.onExit(); }),
      ]);
    }
    final q = l.quiz[quizIndex];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Question ${quizIndex + 1} of ${l.quiz.length}', style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      Text(q.question, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      ...List.generate(q.options.length, (i) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: JLSecondaryButton(label: q.options[i], onPressed: showQuizAnswer ? null : () { jlTapFeedback(); setState(() { quizSelected = i; showQuizAnswer = true; if (i == q.correctIndex) quizScore++; }); }),
          )),
      if (showQuizAnswer) ...[
        JLAnswerFeedback(
          correct: quizSelected == q.correctIndex,
          child: JLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(quizSelected == q.correctIndex ? 'Correct!' : 'Not quite. Correct answer: ${q.options[q.correctIndex]}', style: const TextStyle(fontWeight: FontWeight.w800)),
            Text(q.explanation),
          ])),
        ),
        const SizedBox(height: 12),
        JLPrimaryButton(label: quizIndex == l.quiz.length - 1 ? 'See result' : 'Next question', onPressed: () {
          if (quizIndex == l.quiz.length - 1) { setState(() => quizDone = true); } else { setState(() { quizIndex++; quizSelected = null; showQuizAnswer = false; }); }
        }),
      ],
    ]);
  }
}

/// Mock Pro payment sheet — design only in v0.1.
/// Papi (MVola / Orange Money / Airtel Money) is NOT called. No live keys.
/// v0.2: Papi test mode, then live only after owner approval.
Future<bool?> showProSheet(BuildContext context, AppState state) {
  String method = 'MVola';
  bool processing = false;
  bool payHelp = false;
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) => SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.viewInsetsOf(ctx).bottom),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Unlock Pro', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            const Text('Full lessons, unlimited. Offline. Speaking practice.', style: TextStyle(fontSize: 16)),
            const SizedBox(height: 12),
            // Tim Gabe — cohesion: the same limit badge as Home, Lesson
            // Player, Pro Gate and Profile. Same words, same refresh.
            const JLLimitBadge(isPro: false, wordsDone: 3),
            const SizedBox(height: 12),
            const Text('Price to confirm with the owner before launch. Mock payment in v0.1 — no money is taken.', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            ...['MVola', 'Orange Money', 'Airtel Money'].map((m) => RadioListTile<String>(title: Text(m), value: m, groupValue: method, activeColor: const Color(0xFF111111), onChanged: processing ? null : (v) => setSheet(() => method = v!))),
            const SizedBox(height: 8),
            // Tim Gabe — design theater: paying shows the system working
            // ("Contacting MVola…"), never a dead tap.
            if (processing)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text('Contacting your mobile money… please wait, do not close the app.', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            JLPrimaryButton(
              label: processing ? 'Processing…' : 'Pay with $method (mock — no money taken)',
              onPressed: processing
                  ? null
                  : () {
                      jlTapFeedback();
                      setSheet(() => processing = true);
                      Future<void>.delayed(const Duration(seconds: 1), () {
                        state.unlockProMock(method);
                        Navigator.of(ctx).pop(true);
                      });
                    },
            ),
            const SizedBox(height: 8),
            JLSecondaryButton(label: 'Not now', onPressed: processing ? null : () => Navigator.of(ctx).pop(false)),
            const SizedBox(height: 8),
            // Tim Gabe — service recovery for a failed payment, designed
            // like a success screen: what to check, try again, and what
            // is safe. In the same screen, not a dead end.
            TextButton(
              onPressed: () => setSheet(() => payHelp = !payHelp),
              child: const Text("Payment didn't work?", style: TextStyle(color: Color(0xFF111111), fontWeight: FontWeight.w700)),
            ),
            if (payHelp) ...[
              JLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Payment help', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Text('1. Check your $method balance — the payment needs enough money.\n2. Check your phone number is the one linked to $method.\n3. Tap Pay again — your lesson progress is saved, nothing is lost.', style: const TextStyle(fontSize: 15, height: 1.5)),
                const SizedBox(height: 4),
                const Text('If money left your account but Pro did not unlock, keep your mobile-money receipt — support will refund from it in v0.2. No money is taken when a payment fails.', style: TextStyle(fontSize: 15, height: 1.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                JLSecondaryButton(label: 'Try again', onPressed: () => setSheet(() => payHelp = false)),
              ])),
            ],
          ]),
        ))),
  );
}
