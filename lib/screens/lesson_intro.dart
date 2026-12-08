import 'package:flutter/material.dart';
import '../main.dart';
import '../services/app_state.dart';
import '../widgets/illustrations.dart';

/// Lesson intro (Figma 01 Learn / lesson intro): the lesson title,
/// an "about 3 minutes" estimate and the one goal, with a clear
/// Start button. Shown before the player opens.
class LessonIntroScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback onStart;
  final VoidCallback onExit;
  const LessonIntroScreen(
      {super.key, required this.state, required this.onStart, required this.onExit});

  @override
  Widget build(BuildContext context) {
    final d = state.duoLesson;
    final title = d?.title ?? state.lesson?.title ?? 'Lesson';
    final goal = d?.goal ?? state.lesson?.situation ?? '';
    return Scaffold(
      appBar: JLAppBar(title: 'Lesson', onBack: onExit),
      body: SafeArea(
        child: JLPage(
          child: JLScrollColumn(
            children: [
              const Center(child: JLMascot(size: 96)),
              const SizedBox(height: 16),
              Text(title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: jlFont(context, 28),
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              const Center(
                  child: Text('About 3 minutes • 12 quick exercises',
                      style: TextStyle(color: JLColors.muted, fontSize: 15))),
              const SizedBox(height: 16),
              JLCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('One goal',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(goal,
                          style: const TextStyle(fontSize: 16, height: 1.5)),
                    ]),
              ),
              const SizedBox(height: 16),
              const Text('5 hearts • Wrong answers cost 1 heart — and you retry the same question. Finish the lesson to earn +15 XP.',
                  style: TextStyle(fontSize: 15, height: 1.5)),
              const Spacer(),
              JLPrimaryButton(label: 'Start lesson', onPressed: onStart),
              const SizedBox(height: 12),
              JLSecondaryButton(label: 'Not now', onPressed: onExit),
            ],
          ),
        ),
      ),
    );
  }
}
