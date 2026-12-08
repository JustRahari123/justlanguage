import 'package:flutter/material.dart';
import '../main.dart';
import '../services/app_state.dart';
import '../widgets/illustrations.dart';

/// Home — colorful Duolingo-style: logo + greeting, colorful streak /
/// XP / words stats, a bright Unit banner with a lesson path of
/// colorful nodes, then the lesson card, Exam card and links.
class HomeScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback onLesson, onQuiz, onReview, onProfile;
  final VoidCallback? onExam;
  const HomeScreen({super.key, required this.state, required this.onLesson, required this.onQuiz, required this.onReview, required this.onProfile, this.onExam});

  @override
  Widget build(BuildContext context) {
    final lesson = state.lesson;
    const trackName = 'English'; // JustLanguage teaches English only.
    return Scaffold(
      appBar: AppBar(
          title: const Text('JustLanguage', style: TextStyle(fontWeight: FontWeight.w900, color: JLColors.green)),
          actions: [IconButton(icon: const Icon(Icons.person, color: JLColors.blue), onPressed: onProfile, tooltip: 'Profile')]),
      body: SafeArea(
        child: JLPage(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const JLLogo(size: 56),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Hello, ${state.userName ?? 'Learner'}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: JLColors.ink)),
                    Text('Learning $trackName • Level ${state.level}', style: const TextStyle(color: JLColors.muted)),
                  ]),
                ),
              ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _Stat(label: 'Streak', value: '${state.streak} day${state.streak == 1 ? '' : 's'}', icon: Icons.local_fire_department, color: JLColors.orange, tint: JLColors.orangeLight)),
            const SizedBox(width: 12),
            Expanded(child: _Stat(label: 'XP', value: '${state.xp}', icon: Icons.star, color: JLColors.goldDark, tint: JLColors.goldLight)),
            const SizedBox(width: 12),
            Expanded(child: _Stat(label: 'Words', value: '${state.knownWords.length}', icon: Icons.book, color: JLColors.blue, tint: JLColors.blueLight)),
          ]),
          const SizedBox(height: 20),
          if (lesson == null) ...[
            // Tim Gabe — service recovery: same card as the Lesson
            // Player. What happened, what is safe, Try again + a way out.
            JLRecoveryCard(
              title: 'This lesson is being checked.',
              whatHappened: 'Today\'s lesson didn\'t load. This can happen when the lesson file is being updated.',
              fixLabel: 'Try again',
              onFix: () => state.loadLesson(),
              altLabel: 'Go to Review',
              onAlt: onReview,
            ),
          ] else ...[
            // Lesson path — Unit banner + colorful nodes, Duolingo-style.
            // Only when a lesson loaded: with no lesson, the recovery
            // card comes first instead.
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: const BoxDecoration(color: JLColors.green, borderRadius: BorderRadius.all(Radius.circular(20))),
              child: const Text('UNIT 1 • FOOD & RESTAURANT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
            ),
            const SizedBox(height: 12),
            const SizedBox(
              height: 56,
              child: Stack(
                children: [
                  Positioned(left: 28, right: 28, top: 24, child: Divider(color: JLColors.line, thickness: 4, height: 4)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _PathNode(color: JLColors.green, icon: Icons.star, current: true),
                      _PathNode(color: JLColors.blue, label: '2'),
                      _PathNode(color: JLColors.purple, label: '3'),
                      _PathNode(color: JLColors.orange, label: '4'),
                      _PathNode(color: JLColors.pink, label: '5'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            JLCard(tint: JLColors.greenTint, borderColor: JLColors.greenLight, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('${lesson.level} • Theme ${lesson.theme} • Food & Restaurant', style: const TextStyle(color: JLColors.muted, fontSize: 13))),
                const JLCoffeeCup(size: 40),
              ]),
              const SizedBox(height: 6),
              const Text("Today's Lesson", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: JLColors.greenDark)),
              Text(lesson.title, style: TextStyle(fontSize: jlFont(context, 24), fontWeight: FontWeight.w900, color: JLColors.ink)),
              const SizedBox(height: 6),
              Text(lesson.situation, style: const TextStyle(fontSize: 16, color: JLColors.ink)),
              Text('Goal: ${lesson.goal}', style: const TextStyle(fontSize: 15, height: 1.5, color: JLColors.ink)),
              const SizedBox(height: 6),
              // No Pro subscription: all lessons are free. The Exam
              // section is where the app earns money — booking the
              // real Duolingo English Test.
              const Text('All lessons free • 12 exercises each', style: TextStyle(fontWeight: FontWeight.w800, color: JLColors.greenDark)),
              const SizedBox(height: 16),
              JLPrimaryButton(label: 'Start full lesson', onPressed: onLesson),
              const SizedBox(height: 12),
              JLPrimaryButton(label: state.dailyQuizDoneToday ? 'Daily Quiz done — ${state.dailyQuizScore}/${state.dailyQuizTotal} • Replay for practice' : "Today's Quiz — 5 questions, free", color: JLColors.orange, shadowColor: JLColors.orangeDark, onPressed: onQuiz),
            ])),
          ],
          const SizedBox(height: 16),
          JLCard(tint: JLColors.blueLight, borderColor: JLColors.blue, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Exam — Duolingo English Test', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: JLColors.blueDark)),
            const SizedBox(height: 6),
            const Text('Practise with a mock test, then book the real exam — Single \$70 or 2 tests \$118. Pay with Mobile Money.', style: TextStyle(fontSize: 15, height: 1.5, color: JLColors.ink)),
            const SizedBox(height: 12),
            JLPrimaryButton(label: 'Exam — practice & book the real test', color: JLColors.blue, shadowColor: JLColors.blueDark, onPressed: onExam ?? () {}),
          ])),
          const SizedBox(height: 16),
          JLSecondaryButton(label: 'Review words', onPressed: onReview),
          const SizedBox(height: 12),
          JLSecondaryButton(label: 'Profile & settings', onPressed: onProfile),
          const SizedBox(height: 16),
          const Center(child: Text('All lessons free.\nBook the real Duolingo English Test in the Exam section.', textAlign: TextAlign.center, style: TextStyle(color: JLColors.muted, fontSize: 13))),
        ]),
          ),
        ),
      ),
    );
  }
}

/// One lesson-path node: a colorful circle. The current lesson is
/// green with a star; later lessons show their number.
class _PathNode extends StatelessWidget {
  final Color color;
  final IconData? icon;
  final String? label;
  final bool current;
  const _PathNode({required this.color, this.icon, this.label, this.current = false});
  @override
  Widget build(BuildContext context) {
    // Raroque L4: the current node pops in once (600ms, then still),
    // so the learner feels where they are on the path.
    final node = Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.45), offset: const Offset(0, 4)),
        ],
      ),
      child: Center(
        child: icon != null
            ? Icon(icon, color: Colors.white, size: 26)
            : Text(label ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
      ),
    );
    if (!current) return node;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.6, end: 1.0),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutBack,
      builder: (context, value, child) =>
          Transform.scale(scale: value, child: child),
      child: node,
    );
  }
}

class _Stat extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  final Color tint;
  const _Stat({required this.label, required this.value, required this.icon, required this.color, required this.tint});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.35), width: 2)),
        child: Column(children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
          Text(label, style: const TextStyle(color: JLColors.muted)),
        ]),
      );
}
