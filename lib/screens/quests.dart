import 'package:flutter/material.dart';
import '../main.dart';
import '../services/app_state.dart';

/// Quests & Leaderboard — Duolingo video study (2026-12-08).
///
/// Quests are XP milestones with green progress bars: earn 20, 100,
/// 200 XP, plus a 1,000-point milestone. The leaderboard ranks by
/// points (the lightning bolt) — and it is honest: it lists only
/// the learner, because there are no other players in this app yet.
/// No fake users, no invented scores. The learner's own points are
/// real, earned lesson by lesson.
///
/// No Pro subscription: quests and the leaderboard are free for
/// every user. Hearts are never sold here — the 50-point heart
/// refill lives on the out-of-hearts screen in the lesson player.
class QuestsScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback onExit;
  const QuestsScreen({super.key, required this.state, required this.onExit});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: JLAppBar(title: 'Quests & Leaderboard', onBack: onExit),
      body: SafeArea(
        child: JLPage(
          child: JLScrollColumn(
            children: [
              const Text(
                'Quests',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: JLColors.ink),
              ),
              const SizedBox(height: 4),
              const Text(
                'Earn XP from lessons. Every quest you finish is a small win.',
                style: TextStyle(fontSize: 15, color: JLColors.muted),
              ),
              const SizedBox(height: 16),
              ...AppState.questTargets.map((target) {
                final done = state.questDone(target);
                final progress = state.questProgress(target);
                final earned = state.xp >= target ? target : state.xp;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: JLCard(
                    tint: done ? JLColors.greenTint : Colors.white,
                    borderColor: done ? JLColors.green : JLColors.line,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Icon(
                            done ? Icons.check_circle : Icons.bolt,
                            color: done ? JLColors.green : JLColors.goldDark,
                            size: 26,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              done
                                  ? 'Earn $target XP — Done!'
                                  : 'Earn $target XP',
                              style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: JLColors.ink),
                            ),
                          ),
                          Text(
                            '$earned / $target XP',
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: JLColors.muted),
                          ),
                        ]),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 14,
                            backgroundColor: JLColors.line,
                            color: JLColors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
              const Text(
                'Leaderboard',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: JLColors.ink),
              ),
              const SizedBox(height: 4),
              const Text(
                'Ranked by points. Just you for now — your points are real, earned from your lessons.',
                style: TextStyle(fontSize: 15, color: JLColors.muted),
              ),
              const SizedBox(height: 16),
              JLCard(
                tint: JLColors.goldLight,
                borderColor: JLColors.gold,
                child: Row(children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                        color: JLColors.gold, shape: BoxShape.circle),
                    child: const Center(
                      child: Text('#1',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 18)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.userName ?? 'Learner',
                          style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: JLColors.ink),
                        ),
                        const Text('Your points — from your lessons',
                            style: TextStyle(color: JLColors.muted)),
                      ],
                    ),
                  ),
                  const Icon(Icons.bolt,
                      color: JLColors.goldDark, size: 26),
                  const SizedBox(width: 4),
                  Text(
                    '${state.xp} XP',
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: JLColors.goldDark),
                  ),
                ]),
              ),
              const SizedBox(height: 16),
              JLPrimaryButton(
                label: 'Back to Home',
                onPressed: onExit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
