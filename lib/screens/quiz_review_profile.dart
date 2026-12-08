import 'package:flutter/material.dart';
import '../main.dart';
import '../services/app_state.dart';
import '../widgets/illustrations.dart';

class DailyQuizScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback onExit;
  const DailyQuizScreen({super.key, required this.state, required this.onExit});
  @override
  State<DailyQuizScreen> createState() => _DailyQuizScreenState();
}

class _DailyQuizScreenState extends State<DailyQuizScreen> {
  int index = 0;
  int score = 0;
  int? selected;
  bool showAnswer = false;
  bool done = false;

  @override
  void initState() {
    super.initState();
    // Tim Gabe — service recovery: "Try again" reloads, and this screen
    // rebuilds when the load finishes (or fails again).
    widget.state.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    widget.state.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.state.lesson;
    if (lesson == null) {
      return Scaffold(
        appBar: JLAppBar(title: 'Daily Quiz', onBack: widget.onExit),
        body: SafeArea(
          child: JLPage(
            child: JLScrollColumn(
              children: [
                JLRecoveryCard(
                  title: 'Daily Quiz is being checked.',
                  whatHappened: 'Today\'s quiz didn\'t load. This can happen when the lesson file is being updated.',
                  fixLabel: 'Try again',
                  onFix: () => widget.state.loadLesson(),
                  altLabel: 'Back to Home',
                  onAlt: widget.onExit,
                ),
              ],
            ),
          ),
        ),
      );
    }
    final qs = lesson.dailyQuiz;
    if (done) {
      return Scaffold(
        appBar: JLAppBar(title: 'Daily Quiz', onBack: widget.onExit),
        body: SafeArea(
          child: JLPage(
            child: JLScrollColumn(
              children: [
                Center(child: JLCelebration(xp: score * 2, title: 'Free every day. Based on today\'s lesson.')),
                const SizedBox(height: 16),
                Text('Daily Quiz: $score / ${qs.length}', style: TextStyle(fontSize: jlFont(context, 26), fontWeight: FontWeight.w900)),
                const Spacer(),
                JLPrimaryButton(label: 'Back to Home', onPressed: () { jlTapFeedback(); widget.state.completeDailyQuiz(score, qs.length); widget.onExit(); }),
              ],
            ),
          ),
        ),
      );
    }
    final q = qs[index];
    // Cohesion (Tim Gabe): the quiz answers exactly like a lesson
    // exercise — pick an answer, Check, then instant feedback and
    // Next. Same buttons, same feedback style, one product.
    JLOptionState optionState(int i) {
      if (!showAnswer) {
        return selected == i ? JLOptionState.selected : JLOptionState.normal;
      }
      if (i == q.correctIndex) return JLOptionState.correct;
      if (i == selected) return JLOptionState.wrong;
      return JLOptionState.normal;
    }

    return Scaffold(
      appBar: JLAppBar(title: 'Daily Quiz ${index + 1} / ${qs.length}', onBack: widget.onExit),
      body: SafeArea(
        child: JLPage(
          child: JLScrollColumn(
            children: [
              const Text('Free, 5 questions, every day.', style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 12),
              Text(q.question, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              ...List.generate(q.options.length, (i) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: JLOptionButton(
                      label: q.options[i],
                      state: optionState(i),
                      onPressed: showAnswer
                          ? null
                          : () {
                              jlTapFeedback();
                              setState(() => selected = i);
                            },
                    ),
                  )),
              if (!showAnswer) ...[
                const SizedBox(height: 4),
                JLPrimaryButton(
                  label: 'Check',
                  onPressed: selected == null
                      ? null
                      : () {
                          jlTapFeedback();
                          setState(() {
                            showAnswer = true;
                            if (selected == q.correctIndex) score++;
                          });
                        },
                ),
              ],
              if (showAnswer) ...[
                JLAnswerFeedback(
                  correct: selected == q.correctIndex,
                  child: JLCard(tint: selected == q.correctIndex ? JLColors.greenTint : JLColors.redLight, borderColor: selected == q.correctIndex ? JLColors.greenLight : JLColors.redLight, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(selected == q.correctIndex ? 'Correct!' : 'Correct answer: ${q.options[q.correctIndex]}', style: TextStyle(fontWeight: FontWeight.w800, color: selected == q.correctIndex ? JLColors.greenDark : JLColors.redDark)), Text(q.explanation)])),
                ),
                const SizedBox(height: 12),
                JLPrimaryButton(label: index == qs.length - 1 ? 'See result' : 'Next question', onPressed: () { if (index == qs.length - 1) { setState(() => done = true); } else { setState(() { index++; selected = null; showAnswer = false; }); } }),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ReviewScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback onExit;
  const ReviewScreen({super.key, required this.state, required this.onExit});
  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  int index = 0;
  bool showMeaning = false;

  /// Tim Gabe — design theater: marking a word can be taken back.
  /// After advancing, a "Word saved. Undo" bar appears for 4 seconds.
  /// The message says what actually happened: "I knew it" saves the
  /// word; "I didn't know" puts it back for tomorrow.
  void _advance({required bool knew}) {
    final prev = index;
    setState(() {
      index++;
      showMeaning = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(knew
            ? 'Word saved.'
            : "We'll show this word again tomorrow."),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => setState(() {
            index = prev;
            showMeaning = true;
          }),
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.state.lesson;
    final words = lesson == null ? [] : lesson.words;
    return Scaffold(
      appBar: JLAppBar(title: 'Review', onBack: widget.onExit),
      body: SafeArea(
        child: JLPage(
          child: JLScrollColumn(
            children: [
              const Text('Review all words from your lessons.', style: TextStyle(fontSize: 16, height: 1.5)),
              const SizedBox(height: 16),
              if (words.isEmpty) ...[
                const Center(child: JLBookOpen(size: 72)),
                const SizedBox(height: 12),
                const Text('No words yet. Do today\'s lesson first.'),
                const SizedBox(height: 16),
                // Tim Gabe — design theater: an empty list is not a dead
                // end. One clear next step, in the same screen.
                JLPrimaryButton(label: "Start today's lesson", onPressed: widget.onExit),
              ],
              if (words.isNotEmpty && index >= words.length) ...[
                const Center(child: JLBookOpen(size: 72)),
                const SizedBox(height: 12),
                const Text('Review done for today. Well done!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                const Spacer(),
                JLPrimaryButton(label: 'Back to Home', onPressed: widget.onExit),
              ],
              if (words.isNotEmpty && index < words.length) ...[
                Text('Card ${index + 1} of ${words.length}', style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                JLCard(tint: JLColors.blueLight, borderColor: JLColors.blue, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(words[index].word, style: TextStyle(fontSize: jlFont(context, 28), fontWeight: FontWeight.w900, color: JLColors.blueDark)),
                  Text(words[index].pronunciation),
                  if (showMeaning) ...[
                    const SizedBox(height: 8),
                    Text('${words[index].fr} • ${words[index].mg}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    Text('Example: ${words[index].exampleEn}'),
                  ],
                ])),
                const SizedBox(height: 16),
                if (!showMeaning) JLPrimaryButton(label: 'Show meaning', onPressed: () => setState(() => showMeaning = true)),
                if (showMeaning) ...[
                  JLPrimaryButton(label: 'I knew it', onPressed: () => _advance(knew: true)),
                  const SizedBox(height: 12),
                  JLSecondaryButton(label: "I didn't know — show again tomorrow", onPressed: () => _advance(knew: false)),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ProfileScreen extends StatelessWidget {
  final AppState state;
  final LessonAudio audio;
  final VoidCallback onExit;
  final VoidCallback onVoice;
  final VoidCallback? onExam;
  const ProfileScreen({super.key, required this.state, required this.audio, required this.onExit, required this.onVoice, this.onExam});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: JLAppBar(title: 'Profile', onBack: onExit),
        body: SafeArea(
          child: JLPage(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(state.userName ?? 'Learner', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            Text(state.userEmail ?? ''),
            Text('Learning English • Level ${state.level} • All lessons free'),
            const SizedBox(height: 16),
            Row(children: [Expanded(child: _Info('Streak', '${state.streak} days', JLColors.orange, JLColors.orangeLight)), const SizedBox(width: 12), Expanded(child: _Info('XP', '${state.xp}', JLColors.goldDark, JLColors.goldLight)), const SizedBox(width: 12), Expanded(child: _Info('Words', '${state.knownWords.length}', JLColors.blue, JLColors.blueLight))]),
            const SizedBox(height: 20),
            const Text('Lessons & Exam', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: JLColors.green)),
            const SizedBox(height: 8),
            const JLCard(tint: JLColors.greenTint, borderColor: JLColors.greenLight, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('All lessons free', style: TextStyle(fontWeight: FontWeight.w800, color: JLColors.greenDark)),
              Text('• Daily Quiz (5 questions)\n• Full lesson (12 exercises) every day'),
              SizedBox(height: 12),
              Text('Exam — Duolingo English Test', style: TextStyle(fontWeight: FontWeight.w800, color: JLColors.blueDark)),
              Text('• Free mock practice test\n• Book the real test: Single \$70 or 2 tests \$118\n• Pay with Mobile Money, get a voucher code'),
            ])),
            const SizedBox(height: 16),
            JLPrimaryButton(label: 'Exam — practice & book the real test', onPressed: onExam ?? () {}),
            const SizedBox(height: 12),
            JLSecondaryButton(label: 'Voice: ${audio.selectedVoice?.displayName ?? 'Female • American English'} — change voice', onPressed: onVoice),
            const SizedBox(height: 12),
            JLSecondaryButton(label: 'Translation language: ${state.translationLang == 'malagasy' ? 'Malagasy' : 'French'} — tap to switch', onPressed: () { state.chooseTranslationLang(state.translationLang == 'malagasy' ? 'french' : 'malagasy'); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Translation language: ${state.translationLang == 'malagasy' ? 'Malagasy' : 'French'}.'))); }),
            const SizedBox(height: 12),
            JLSecondaryButton(label: 'Log out', onPressed: () { state.logOut(); onExit(); }),
            const SizedBox(height: 16),
            const Center(child: Text('JustLanguage v0.1 • No live payments yet.\nExam booking payment in v0.1 is a mock — no money is taken.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 13))),
          ]),
          ),
        ),
      ),
    );
}

class _Info extends StatelessWidget {
  final String label, value;
  final Color color;
  final Color tint;
  const _Info(this.label, this.value, this.color, this.tint);
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.35), width: 2)), child: Column(children: [Text(value, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: color)), Text(label, style: const TextStyle(color: JLColors.muted))]));
}

/// Profile → Voice: the phone's real installed English voices, each
/// with a "Hear sample" button so the user picks by listening, not
/// by a name. The choice is saved and used by the lesson player,
/// the word speaker and the speak step. Default: Female, American
/// English (en-US) — picked by rule, never a hard-coded voice name.
class VoiceSettingsScreen extends StatefulWidget {
  final LessonAudio audio;
  final VoidCallback onExit;
  const VoiceSettingsScreen({super.key, required this.audio, required this.onExit});
  @override
  State<VoiceSettingsScreen> createState() => _VoiceSettingsScreenState();
}

class _VoiceSettingsScreenState extends State<VoiceSettingsScreen> {
  LessonAudio get audio => widget.audio;
  String? previewing;

  @override
  void initState() {
    super.initState();
    audio.addListener(_onAudioChanged);
    audio.loadVoices();
  }

  @override
  void dispose() {
    audio.removeListener(_onAudioChanged);
    super.dispose();
  }

  void _onAudioChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: JLAppBar(title: 'Voice', onBack: widget.onExit),
        body: SafeArea(
          child: JLPage(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Choose your lesson voice', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                const Text('Tap "Hear sample" to listen to a voice, then tap the voice to use it in all lessons. Default: Female, American English.', style: TextStyle(fontSize: 16, height: 1.5)),
                const SizedBox(height: 8),
                if (audio.audioError != null) Text(audio.audioError!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
                if (!audio.voicesLoaded) ...[
                  const SizedBox(height: 16),
                  const Text('Loading voices from your phone…', style: TextStyle(color: Colors.grey)),
                ],
                if (audio.voicesLoaded && audio.englishVoices.isEmpty) ...[
                  const SizedBox(height: 16),
                  const Text("No English voice was found on this phone. The app will use your phone's default voice. Install an English voice in your phone Settings → Text-to-Speech, then come back to this screen — the list loads again when you open it.", style: TextStyle(fontSize: 16, height: 1.5)),
                  const SizedBox(height: 16),
                  JLSecondaryButton(label: 'Back to Profile', onPressed: widget.onExit),
                ],
                if (audio.voicesLoaded) ...[
                  const SizedBox(height: 16),
                  ...audio.englishVoices.map((v) {
                    final selected = audio.selectedVoice?.name == v.name && audio.selectedVoice?.locale == v.locale;
                    final isPreviewing = previewing == v.name && audio.playingLabel == 'sample:${v.name}';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: JLCard(tint: selected ? JLColors.greenTint : null, borderColor: selected ? JLColors.green : null, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(child: Text(v.displayName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                          if (selected) const Text('✓ Using', style: TextStyle(fontWeight: FontWeight.w800, color: JLColors.greenDark)),
                        ]),
                        Text(v.name, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                        const SizedBox(height: 8),
                        Row(children: [
                          Expanded(child: JLSecondaryButton(label: isPreviewing ? 'Playing sample…' : 'Hear sample', onPressed: () async { setState(() => previewing = v.name); await audio.previewVoice(v); if (mounted) setState(() => previewing = null); })),
                          const SizedBox(width: 8),
                          Expanded(child: JLPrimaryButton(label: selected ? 'Using this voice' : 'Use this voice', onPressed: selected ? null : () async { await audio.selectVoice(v); if (!context.mounted) return; ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Voice set to ${v.displayName}.'))); })),
                        ]),
                      ])),
                    );
                  }),
                  const SizedBox(height: 8),
                  JLSecondaryButton(label: 'Back to default (Female, American English)', onPressed: () async { await audio.useDefaultVoice(); if (!context.mounted) return; ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Voice set back to the default.'))); }),
                ],
              ]),
            ),
          ),
        ),
      );
}
