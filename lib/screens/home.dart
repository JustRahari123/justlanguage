import 'package:flutter/material.dart';
import '../main.dart';
import '../services/app_state.dart';
import '../widgets/illustrations.dart';
import '../widgets/premium.dart';

class HomeScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback onLesson, onQuiz, onReview, onProfile;
  const HomeScreen({super.key, required this.state, required this.onLesson, required this.onQuiz, required this.onReview, required this.onProfile});

  @override
  Widget build(BuildContext context) {
    final lesson = state.lesson;
    final trackName = state.track == 'english' ? 'English' : 'French';
    return Scaffold(
      appBar: AppBar(title: const Text('JustLanguage', style: TextStyle(fontWeight: FontWeight.w900)), actions: [IconButton(icon: const Icon(Icons.person), onPressed: onProfile, tooltip: 'Profile')]),
      body: SafeArea(
        child: JLPage(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const JLMascot(size: 64),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Hello, ${state.userName ?? 'Learner'}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                    Text('Learning $trackName • Level ${state.level}', style: const TextStyle(color: Colors.grey)),
                  ]),
                ),
              ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _Stat(label: 'Streak', value: '${state.streak} day${state.streak == 1 ? '' : 's'}')),
            const SizedBox(width: 12),
            Expanded(child: _Stat(label: 'XP', value: '${state.xp}')),
            const SizedBox(width: 12),
            Expanded(child: _Stat(label: 'Words', value: '${state.knownWords.length}')),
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
            JLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('${lesson.level} • Theme ${lesson.theme} • Food & Restaurant', style: const TextStyle(color: Colors.grey, fontSize: 13))),
                const JLCoffeeCup(size: 40),
              ]),
              const SizedBox(height: 6),
              Text("Today's Lesson", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text(lesson.title, style: TextStyle(fontSize: jlFont(context, 24), fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              Text(lesson.situation, style: const TextStyle(fontSize: 16)),
              Text('Goal: ${lesson.goal}', style: const TextStyle(fontSize: 15, height: 1.5)),
              const SizedBox(height: 6),
              // Tim Gabe — cohesion: the SAME limit badge as Lesson,
              // Pro Gate, Profile and the paywall.
              JLLimitBadge(isPro: state.isPro, wordsDone: state.isPro ? 8 : 3),
              const SizedBox(height: 16),
              JLPrimaryButton(label: state.teaserDoneToday && !state.isPro ? 'Teaser done — Unlock Pro to continue' : (state.isPro ? 'Start full lesson' : 'Start free teaser'), onPressed: onLesson),
              const SizedBox(height: 12),
              JLSecondaryButton(label: state.dailyQuizDoneToday ? 'Daily Quiz done — ${state.dailyQuizScore}/${state.dailyQuizTotal} • Replay for practice' : "Today's Quiz — 5 questions, free", onPressed: onQuiz),
            ])),
          ],
          const SizedBox(height: 16),
          JLSecondaryButton(label: 'Review words', onPressed: onReview),
          const SizedBox(height: 12),
          JLSecondaryButton(label: state.isPro ? 'Pro — You are Pro' : 'Unlock Pro — full lessons, unlimited', onPressed: onProfile),
          const SizedBox(height: 16),
          const Center(child: Text('Free: daily quiz + short teaser every day.\nPro: full lessons, unlimited, offline.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 13))),
        ]),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label, value;
  const _Stat({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE5E5E5))),
        child: Column(children: [Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)), Text(label, style: const TextStyle(color: Colors.grey))]),
      );
}
