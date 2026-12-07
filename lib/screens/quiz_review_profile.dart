import 'package:flutter/material.dart';
import '../main.dart';
import '../services/app_state.dart';
import '../widgets/illustrations.dart';
import 'lesson_player.dart';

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
                Center(child: JLCelebration(xp: score * 2, title: 'Free every day. Based on today\'s teaser: the dialogue + first 3 words.')),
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
              ...List.generate(q.options.length, (i) => Padding(padding: const EdgeInsets.only(bottom: 12), child: JLSecondaryButton(label: q.options[i], onPressed: showAnswer ? null : () { jlTapFeedback(); setState(() { selected = i; showAnswer = true; if (i == q.correctIndex) score++; }); }))),
              if (showAnswer) ...[
                JLAnswerFeedback(
                  correct: selected == q.correctIndex,
                  child: JLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(selected == q.correctIndex ? 'Correct!' : 'Correct answer: ${q.options[q.correctIndex]}', style: const TextStyle(fontWeight: FontWeight.w800)), Text(q.explanation)])),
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
  void _advance() {
    final prev = index;
    setState(() {
      index++;
      showMeaning = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Word saved.'),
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
    final words = lesson == null ? [] : (widget.state.isPro ? lesson.words : lesson.freeWords);
    return Scaffold(
      appBar: JLAppBar(title: 'Review', onBack: widget.onExit),
      body: SafeArea(
        child: JLPage(
          child: JLScrollColumn(
            children: [
              Text(widget.state.isPro ? 'Review all words from your lessons.' : 'Free review: only words from the teaser. Pro reviews all words.', style: const TextStyle(fontSize: 16, height: 1.5)),
              const SizedBox(height: 16),
              if (words.isEmpty) ...[
                const Center(child: JLBookOpen(size: 72)),
                const SizedBox(height: 12),
                const Text('No words yet. Do today\'s teaser first.'),
                const SizedBox(height: 16),
                // Tim Gabe — design theater: an empty list is not a dead
                // end. One clear next step, in the same screen.
                JLPrimaryButton(label: "Start today's teaser", onPressed: widget.onExit),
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
                JLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(words[index].word, style: TextStyle(fontSize: jlFont(context, 28), fontWeight: FontWeight.w900)),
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
                  JLPrimaryButton(label: 'I knew it', onPressed: _advance),
                  const SizedBox(height: 12),
                  JLSecondaryButton(label: "I didn't know — show again tomorrow", onPressed: _advance),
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
  final VoidCallback onExit;
  const ProfileScreen({super.key, required this.state, required this.onExit});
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
            Text('Learning ${state.track == 'english' ? 'English' : 'French'} • Level ${state.level} • ${state.isPro ? 'Pro' : 'Free'}'),
            const SizedBox(height: 16),
            Row(children: [Expanded(child: _Info('Streak', '${state.streak} days')), const SizedBox(width: 12), Expanded(child: _Info('XP', '${state.xp}')), const SizedBox(width: 12), Expanded(child: _Info('Words', '${state.knownWords.length}'))]),
            const SizedBox(height: 20),
            const Text('Free vs Pro', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            // Tim Gabe — cohesion: the SAME limit badge as Home, Lesson
            // Player, Pro Gate and the paywall.
            JLLimitBadge(isPro: state.isPro, wordsDone: state.isPro ? 8 : 3),
            const SizedBox(height: 12),
            const JLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Free — forever', style: TextStyle(fontWeight: FontWeight.w800)),
              Text('• Daily Quiz (5 questions)\n• Short teaser lesson (dialogue + 3 words)'),
              SizedBox(height: 12),
              Text('Pro — full lessons', style: TextStyle(fontWeight: FontWeight.w800)),
              Text('• Full lesson, all 5 steps\n• Unlimited lessons per day\n• Speaking practice, offline download'),
            ])),
            const SizedBox(height: 16),
            if (!state.isPro) JLPrimaryButton(label: 'Unlock Pro', onPressed: () async { await showProSheet(context, state); }) else const Text('You are Pro. Thank you!', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 12),
            JLSecondaryButton(label: 'Switch track (English / French)', onPressed: () { state.chooseTrack(state.track == 'english' ? 'french' : 'english'); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Track switched to ${state.track}. Progress is separate per track.'))); }),
            const SizedBox(height: 12),
            JLSecondaryButton(label: 'Log out', onPressed: () { state.logOut(); onExit(); }),
            const SizedBox(height: 16),
            const Center(child: Text('JustLanguage v0.1 • No live payments yet.\nPro payment in v0.1 is a mock — no money is taken.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 13))),
          ]),
          ),
        ),
      ),
    );
}

class _Info extends StatelessWidget {
  final String label, value;
  const _Info(this.label, this.value);
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(12)), child: Column(children: [Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)), Text(label, style: const TextStyle(color: Colors.grey))]));
}
