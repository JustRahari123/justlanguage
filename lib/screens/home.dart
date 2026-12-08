import 'package:flutter/material.dart';
import '../main.dart';
import '../services/app_state.dart';

/// Home — colorful Duolingo-style: logo + greeting, colorful streak /
/// XP / words stats, a winding lesson path (Duolingo video study,
/// 2026-12-08), then the lesson card, Quests card, Exam card and links.
///
/// The Learn path is linear, like the Duolingo clone in the video:
/// a finished lesson is a green circle with a white check, the next
/// lesson is a star, locked lessons are grey with a lock, and a crown
/// marks the end of each unit. Finishing a lesson unlocks the next
/// one; finished lessons stay replayable. Points are shown with a
/// lightning bolt, as in the video.
class HomeScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback onLesson, onQuiz, onReview, onProfile;
  final VoidCallback? onExam;
  final VoidCallback? onQuests;
  final VoidCallback? onCourses;
  final VoidCallback? onShop;
  const HomeScreen({super.key, required this.state, required this.onLesson, required this.onQuiz, required this.onReview, required this.onProfile, this.onExam, this.onQuests, this.onCourses, this.onShop});

  @override
  Widget build(BuildContext context) {
    final lesson = state.lesson;
    final trackName = state.activeCourseName;
    final nextIndex = state.nextDuoLessonIndex;
    final nextDuo = state.duoLessons.isNotEmpty
        ? state.duoLessons[nextIndex.clamp(0, state.duoLessons.length - 1)]
        : null;
    return Scaffold(
      appBar: AppBar(
          title: const Text('JustLanguage', style: TextStyle(fontWeight: FontWeight.w900, color: JLColors.violet)),
          actions: [IconButton(icon: const Icon(Icons.person, color: JLColors.violet), onPressed: onProfile, tooltip: 'Profile')]),
      body: SafeArea(
        child: JLPage(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                JLProfileAvatar(photoBase64: state.profilePhotoBase64, name: state.userName ?? 'Learner', size: 56),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Hello, ${state.userName ?? 'Learner'}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: JLColors.ink)),
                    Text('Learning $trackName • Level ${state.level}', style: const TextStyle(color: JLColors.muted)),
                  ]),
                ),
              ]),
          const SizedBox(height: 16),
          if (state.enrollments.isNotEmpty &&
              !state.isCourseActive(state.activeCourseLang)) ...[
            JLCard(
              tint: JLColors.coralLight,
              borderColor: JLColors.coral,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        'Your ${state.activeCourseName} class is locked — ${state.activePaymentLabel}.',
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: JLColors.coralDark)),
                    const SizedBox(height: 6),
                    const Text(
                        'Finish your payment to start learning. Your progress is safe.',
                        style: TextStyle(fontSize: 15)),
                    const SizedBox(height: 12),
                    JLPrimaryButton(
                        label: 'Go to My Courses',
                        onPressed: onCourses ?? () {}),
                  ]),
            ),
            const SizedBox(height: 16),
          ],
          if (state.activeCourseLang == 'french') ...[
            const JLCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('French lessons are being prepared.',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800)),
                    SizedBox(height: 6),
                    Text(
                        'Your French class is enrolled — the French lesson content is not in the app yet. Switch to your English class in My Courses to keep learning.',
                        style: TextStyle(fontSize: 15, height: 1.5)),
                  ]),
            ),
            const SizedBox(height: 16),
          ],
          Row(children: [
            Expanded(child: _Stat(label: 'Streak', value: '${state.streak} day${state.streak == 1 ? '' : 's'}', icon: Icons.local_fire_department, color: JLColors.orange, tint: JLColors.orangeLight)),
            const SizedBox(width: 12),
            // Points are shown with a lightning bolt (Duolingo video
            // study, 2026-12-08), not a star.
            Expanded(child: _Stat(label: 'XP', value: '${state.xp}', icon: Icons.bolt, color: JLColors.goldDark, tint: JLColors.goldLight)),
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
            // Winding Learn path — one node per lesson, in order.
            // Unit banners split the path: Unit 1 is Food &
            // Restaurant (Theme 5), Unit 2 is Transport &
            // Directions (Theme 6). A crown ends each unit.
            if (state.duoLessons.isNotEmpty) ...[
              _unitBanner('UNIT 1 • FOOD & RESTAURANT'),
              const SizedBox(height: 12),
              ..._windingPath(context, 0, 5),
              _crownNode(context, unit: 1),
              const SizedBox(height: 12),
              _unitBanner('UNIT 2 • TRANSPORT & DIRECTIONS'),
              const SizedBox(height: 12),
              ..._windingPath(context, 5, 10),
              _crownNode(context, unit: 2),
              const SizedBox(height: 8),
            ],
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFF7C3AED), Color(0xFF4F46E5)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x40171321),
                      offset: Offset(0, 8),
                      blurRadius: 24),
                ],
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${nextDuo?.level ?? lesson.level} • Lesson ${nextIndex + 1} • ${nextDuo != null && nextDuo.theme == 6 ? 'Transport & Directions' : 'Food & Restaurant'}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 6),
                const Text("Today's Lesson", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
                Text(nextDuo?.title ?? lesson.title, style: TextStyle(fontSize: jlFont(context, 24), fontWeight: FontWeight.w900, color: Colors.white)),
                const SizedBox(height: 6),
                Text(nextDuo?.goal ?? lesson.situation, style: const TextStyle(fontSize: 16, color: Colors.white)),
                const SizedBox(height: 6),
                const Text('All lessons free • 12 exercises each', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.white)),
                const SizedBox(height: 6),
                Text('About 3 minutes • One goal: ${nextDuo?.goal ?? lesson.situation}', style: const TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 16),
                JLSecondaryButton(label: 'Start lesson ${nextIndex + 1}', onPressed: () { state.selectDuoLesson(nextIndex); onLesson(); }),
                const SizedBox(height: 12),
                JLPrimaryButton(label: state.dailyQuizDoneToday ? 'Daily Quiz done — ${state.dailyQuizScore}/${state.dailyQuizTotal} • Replay for practice' : "Today's Quiz — 5 questions, free", color: JLColors.amber, shadowColor: JLColors.amberDark, onPressed: onQuiz),
              ]),
            ),
            // All lessons — every Duolingo lesson in the app, in
            // order: Unit 1 Food & Restaurant (1–5), Unit 2
            // Transport & Directions (6–10). Tapping Start picks
            // that lesson and opens the player. Same Duolingo flow
            // for every lesson: 12 exercises, 5 hearts, +2 XP.
            // Locked lessons cannot be started: finish the previous
            // lesson first. Finished lessons stay replayable.
            const SizedBox(height: 20),
            const Text('All lessons', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: JLColors.ink)),
            const SizedBox(height: 8),
            ...state.duoLessons.asMap().entries.map((entry) {
              final i = entry.key;
              final duo = entry.value;
              const color = JLColors.violet;
              final completed = state.isDuoLessonCompleted(i);
              final unlocked = state.isDuoLessonUnlocked(i);
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: JLCard(
                  tint: color.withOpacity(0.08),
                  borderColor: color.withOpacity(0.4),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(color: unlocked ? color : JLColors.line, shape: BoxShape.circle),
                        child: Center(
                          child: completed
                              ? const Icon(Icons.check, color: Colors.white, size: 24)
                              : (unlocked
                                  ? Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18))
                                  : const Icon(Icons.lock, color: Colors.white, size: 20)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Lesson ${i + 1} • Unit ${duo.theme == 6 ? 2 : 1}', style: const TextStyle(color: JLColors.muted, fontSize: 13)),
                        Text(duo.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: JLColors.ink)),
                      ])),
                    ]),
                    const SizedBox(height: 6),
                    Text(duo.goal, style: const TextStyle(fontSize: 14, color: JLColors.ink)),
                    const SizedBox(height: 10),
                    if (!unlocked)
                      JLSecondaryButton(
                        label: 'Locked — finish Lesson $i first',
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Finish Lesson $i first to unlock this one.')),
                          );
                        },
                      )
                    else
                      JLSecondaryButton(
                        label: completed
                            ? 'Replay lesson ${i + 1} ✓'
                            : (state.currentDuoIndex == i
                                ? 'Start lesson ${i + 1} — current'
                                : 'Start lesson ${i + 1}'),
                        onPressed: () { state.selectDuoLesson(i); onLesson(); },
                      ),
                  ]),
                ),
              );
            }),
          ],
          if (onQuests != null) ...[
            const SizedBox(height: 4),
            JLCard(tint: JLColors.goldLight, borderColor: JLColors.gold, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                Icon(Icons.bolt, color: JLColors.goldDark, size: 26),
                SizedBox(width: 8),
                Text('Quests & Leaderboard', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: JLColors.goldDark)),
              ]),
              const SizedBox(height: 6),
              const Text('Earn 20, 50, 100, 200, 500, 1,000 XP — and see your rank by points.', style: TextStyle(fontSize: 15, height: 1.5, color: JLColors.ink)),
              const SizedBox(height: 12),
              JLPrimaryButton(label: 'Quests & Leaderboard', color: JLColors.gold, shadowColor: JLColors.goldDark, onPressed: onQuests),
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
          Row(children: [
            Expanded(child: JLSecondaryButton(label: 'My Courses', onPressed: onCourses ?? () {})),
            const SizedBox(width: 12),
            Expanded(child: JLSecondaryButton(label: 'Shop — streak freeze', onPressed: onShop ?? () {})),
          ]),
          const SizedBox(height: 12),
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

  Widget _unitBanner(String text) {
    final isUnit2 = text.contains('UNIT 2');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: isUnit2
            ? const [Color(0xFF4F46E5), Color(0xFF3730A3)]
            : const [Color(0xFF7C3AED), Color(0xFF6D28D9)]),
        borderRadius: const BorderRadius.all(Radius.circular(20)),
      ),
      child: Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
    );
  }

  /// One winding row of the Learn path: lessons [from, to).
  /// Nodes zigzag left — centre — right, like the Duolingo path.
  List<Widget> _windingPath(BuildContext context, int from, int to) {
    const alignments = [-0.8, 0.0, 0.8, 0.0, -0.8];
    final widgets = <Widget>[];
    for (var i = from; i < to && i < state.duoLessons.length; i++) {
      final completed = state.isDuoLessonCompleted(i);
      final unlocked = state.isDuoLessonUnlocked(i);
      final current = i == state.nextDuoLessonIndex && !completed;
      widgets.add(
        Align(
          alignment: Alignment(alignments[(i - from) % alignments.length], 0),
          child: _PathNode(
            color: unlocked ? JLColors.violet : JLColors.line,
            completed: completed,
            current: current,
            locked: !unlocked,
            label: '${i + 1}',
            onTap: () {
              if (!unlocked) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Finish Lesson $i first to unlock this one.')),
                );
                return;
              }
              state.selectDuoLesson(i);
              onLesson();
            },
          ),
        ),
      );
      widgets.add(const SizedBox(height: 10));
    }
    return widgets;
  }

  /// Crown at the end of a unit: gold when the whole unit is done,
  /// grey until then.
  Widget _crownNode(BuildContext context, {required int unit}) {
    final done = state.isUnitComplete(unit);
    return Align(
      alignment: Alignment.center,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: done ? JLColors.amber : JLColors.line,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(color: (done ? JLColors.amber : JLColors.line).withOpacity(0.45), offset: const Offset(0, 4)),
              ],
            ),
            child: const Center(child: Icon(Icons.emoji_events, color: Colors.white, size: 30)),
          ),
          const SizedBox(height: 4),
          Text(
            done ? 'Unit $unit complete!' : 'Unit $unit crown',
            style: const TextStyle(fontWeight: FontWeight.w800, color: JLColors.muted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

/// One lesson-path node: a colorful circle.
/// Finished = green with a white check; current = star that pops in
/// once (600ms, then still); locked = grey with a lock. Tapping a
/// node opens that lesson (or explains the lock).
class _PathNode extends StatelessWidget {
  final Color color;
  final bool completed;
  final bool current;
  final bool locked;
  final String label;
  final VoidCallback? onTap;
  const _PathNode({required this.color, this.completed = false, this.current = false, this.locked = false, required this.label, this.onTap});
  @override
  Widget build(BuildContext context) {
    // Raroque L4: the current node pops in once (600ms, then still),
    // so the learner feels where they are on the path.
    final node = Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: completed ? JLColors.violet : color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(color: (completed ? JLColors.violet : color).withOpacity(0.45), offset: const Offset(0, 4)),
        ],
      ),
      child: Center(
        child: completed
            ? const Icon(Icons.check, color: Colors.white, size: 28)
            : locked
                ? const Icon(Icons.lock, color: Colors.white, size: 24)
                : current
                    ? const Icon(Icons.star, color: JLColors.amber, size: 26)
                    : Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
      ),
    );
    final tappable = GestureDetector(onTap: onTap, child: node);
    if (!current) return tappable;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.6, end: 1.0),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutBack,
      builder: (context, value, child) =>
          Transform.scale(scale: value, child: child),
      child: tappable,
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
