import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:justlanguage/models/duo_exercise.dart';
import 'package:justlanguage/screens/home.dart';
import 'package:justlanguage/screens/lesson_player.dart';
import 'package:justlanguage/screens/quests.dart';
import 'package:justlanguage/services/app_state.dart';

/// A tiny lesson for player widget tests: every exercise is a
/// translate with 3 options, correct answer at [correctIndex].
/// Small on purpose — finishing it takes a few taps, not 12.
/// [count] exercises are generated (default 3); use 6+ when a test
/// needs 5 wrong answers to empty the hearts before the lesson ends.
DuoLessonData smallLesson(
    {required String id, int correctIndex = 0, int count = 3}) {
  const words = ['One', 'Two', 'Three', 'Four', 'Five', 'Six'];
  DuoExercise ex(int n) => DuoExercise(
        id: 't$n',
        type: DuoExerciseType.translateEnFr,
        prompt: '${words[n - 1]}.',
        options: [
          '${words[n - 1]} (a).',
          '${words[n - 1]} (b).',
          '${words[n - 1]} (c).'
        ],
        correctIndex: correctIndex,
        explanation: 'Test explanation.',
        promptMg: 'Fanamarihana fitsapana.',
        explanationMg: 'Fanazavana fitsapana.',
        optionsMg: [
          '${words[n - 1]} (a) mg.',
          '${words[n - 1]} (b) mg.',
          '${words[n - 1]} (c) mg.'
        ],
      );
  return DuoLessonData(
    lessonId: id,
    title: 'Test lesson',
    goal: 'Test goal.',
    level: 'A1',
    theme: 5,
    targetLanguage: 'english',
    baseLanguage: 'french',
    freeExerciseCount: 1,
    startingHearts: 5,
    xpPerExercise: 2,
    dailyGoalXp: 20,
    exercises: [for (var n = 1; n <= count; n++) ex(n)],
  );
}

/// Tap the feedback-bar button after answering: 'Continue', or
/// 'See result' on the last exercise.
Future<void> tapContinue(WidgetTester tester) async {
  final cont = find.text('Continue');
  if (cont.evaluate().isNotEmpty) {
    await tapText(tester, 'Continue');
  } else {
    await tapText(tester, 'See result');
  }
}

/// Tap by text, scrolling it into view first — buttons can sit below
/// the fold in a scrollable column (same pattern as responsive_test).
Future<void> tapText(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

/// Plain unit tests must NOT use rootBundle: loading an asset in a
/// plain test() leaves the test binding in a state where a later
/// testWidgets pumpAndSettle in the same file never settles (proven
/// by A/B runs: widget tests pass alone, hang after a rootBundle
/// plain test). Read the data file directly instead; asset-bundle
/// loading is covered by AppState.loadLesson in the widget tests.
Future<DuoLessonData> loadDuo() async {
  final raw = await File('lib/data/lesson_a1_01_duo.json').readAsString();
  return DuoLessonData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}

/// All 10 Duolingo lesson files, read from disk (same rule as
/// loadDuo: plain tests must not use rootBundle).
Future<List<DuoLessonData>> loadAllDuos() async {
  final out = <DuoLessonData>[];
  for (var i = 1; i <= 10; i++) {
    final raw = await File('lib/data/lesson_a1_${i.toString().padLeft(2, '0')}_duo.json').readAsString();
    out.add(DuoLessonData.fromJson(jsonDecode(raw) as Map<String, dynamic>));
  }
  return out;
}

void main() {
  // Profile persistence uses SharedPreferences on the phone; in
  // tests the plugin has no platform, so use the in-memory mock
  // (otherwise getInstance() never answers and tests hang).
  setUpAll(() => SharedPreferences.setMockInitialValues({}));
  test('A1-01 Duolingo exercises validate: 12 exercises, free 4, hearts 5', () async {
    final duo = await loadDuo();
    expect(duo.validate(), isNull);
    expect(duo.exercises.length, 12);
    expect(duo.freeExerciseCount, 4);
    expect(duo.startingHearts, 5);
    expect(duo.xpPerExercise, 2);
    expect(duo.totalXp, 24);
    expect(duo.dailyGoalXp, 20);
    expect(duo.targetLanguage, 'english');
    expect(duo.baseLanguage, 'french');
    expect(duo.exercises.map((e) => e.type).toSet().length, greaterThan(5));
  });

  test('Every exercise carries a Malagasy translation (French is not removed)', () async {
    final duo = await loadDuo();
    for (final ex in duo.exercises) {
      expect(ex.promptMg, isNotEmpty, reason: '${ex.id} prompt_mg');
      expect(ex.explanationMg, isNotEmpty, reason: '${ex.id} explanation_mg');
      if (ex.options.isNotEmpty) {
        expect(ex.optionsMg.length, ex.options.length,
            reason: '${ex.id} options_mg must match options');
        // French is still there — Malagasy is an addition, not a replacement.
        expect(ex.options.any((o) => o.isNotEmpty), isTrue);
      }
      for (final p in ex.pairs) {
        expect(p.fr, isNotEmpty, reason: '${ex.id} pair French');
        expect(p.mg, isNotEmpty, reason: '${ex.id} pair Malagasy');
      }
    }
    // Spot-check the translations the user already had in the dialogue.
    final ex1 = duo.exercises[0];
    expect(ex1.optionsMg[0], contains('Tongasoa'));
    final ex3 = duo.exercises[2];
    expect(ex3.pairs.firstWhere((p) => p.en == 'coffee').mg, 'kafe');
    expect(ex3.pairs.firstWhere((p) => p.en == 'please').mg, 'azafady');
    final ex8 = duo.exercises[7];
    expect(ex8.pairs.firstWhere((p) => p.en == 'how much').mg, 'ohatrinona');
    final ex12 = duo.exercises[11];
    expect(ex12.correctMg, 'Mba tiako kafe iray.');
  });

  test('A1-02..A1-10 validate: 12 exercises each, FR+MG on every exercise', () async {
    final duos = await loadAllDuos();
    expect(duos.length, 10);
    const expected = [
      ('en-a1-05-01', 'Ordering Coffee at a Cafe', 5),
      ('en-a1-05-02', 'Ordering Food at a Restaurant', 5),
      ('en-a1-05-03', 'At the Supermarket', 5),
      ('en-a1-05-04', "I Like It / I Don't Like It", 5),
      ('en-a1-05-05', 'Asking for the Bill', 5),
      ('en-a1-06-01', 'Taking a Bus', 6),
      ('en-a1-06-02', 'Taking a Taxi', 6),
      ('en-a1-06-03', 'At the Train Station', 6),
      ('en-a1-06-04', 'Asking for Directions', 6),
      ('en-a1-06-05', 'At the Airport', 6),
    ];
    for (var i = 0; i < duos.length; i++) {
      final duo = duos[i];
      expect(duo.validate(), isNull, reason: duo.lessonId);
      expect(duo.lessonId, expected[i].$1);
      expect(duo.title, expected[i].$2);
      expect(duo.theme, expected[i].$3);
      expect(duo.exercises.length, 12);
      expect(duo.targetLanguage, 'english');
      expect(duo.baseLanguage, 'french');
      // Same 12-exercise teaching order as A1-01: listen, translate,
      // match, fill, translate back, listen, grammar, match, fill,
      // translate, speak, build.
      expect(duo.exercises.map((e) => e.type).toList(), [
        DuoExerciseType.listenChoose,
        DuoExerciseType.translateEnFr,
        DuoExerciseType.match,
        DuoExerciseType.fillBlank,
        DuoExerciseType.translateFrEn,
        DuoExerciseType.listenChoose,
        DuoExerciseType.chooseSentence,
        DuoExerciseType.match,
        DuoExerciseType.fillBlank,
        DuoExerciseType.translateEnFr,
        DuoExerciseType.speak,
        DuoExerciseType.wordOrder,
      ]);
      for (final ex in duo.exercises) {
        expect(ex.promptMg, isNotEmpty, reason: '${duo.lessonId} ${ex.id} prompt_mg');
        expect(ex.explanationMg, isNotEmpty, reason: '${duo.lessonId} ${ex.id} explanation_mg');
        if (ex.options.isNotEmpty) {
          expect(ex.optionsMg.length, ex.options.length, reason: '${duo.lessonId} ${ex.id} options_mg');
          expect(ex.options.toSet().length, ex.options.length, reason: '${duo.lessonId} ${ex.id} duplicate options');
        }
      }
    }
  });

  testWidgets('AppState loads all 10 lessons and selects one from the list', (tester) async {
    final s = AppState();
    await s.loadLesson();
    expect(s.duoLessons.length, 10);
    expect(s.duoLesson?.lessonId, 'en-a1-05-01');
    expect(s.currentDuoIndex, 0);
    s.selectDuoLesson(5);
    expect(s.duoLesson?.lessonId, 'en-a1-06-01');
    expect(s.duoLesson?.title, 'Taking a Bus');
    expect(s.currentDuoIndex, 5);
    s.selectDuoLesson(99); // out of range is ignored
    expect(s.currentDuoIndex, 5);
    s.selectDuoLesson(0);
    expect(s.duoLesson?.lessonId, 'en-a1-05-01');
  });

  test('Validation rejects an exercise missing its Malagasy translation', () {
    const bad = DuoExercise(
      id: 'bad',
      type: DuoExerciseType.translateEnFr,
      prompt: 'Hello.',
      options: ['Bonjour.'],
      correctIndex: 0,
      explanation: 'Hello = Bonjour.',
      // promptMg / explanationMg / optionsMg all missing on purpose.
    );
    expect(bad.validate(), isNotNull);
  });

  test('DuoProgress: +2 XP per correct first try, wrong costs 1 heart and stays on the same exercise', () {
    final p = DuoProgress(total: 12, startingHearts: 5, xpPerExercise: 2);
    p.record(true);
    expect(p.xp, 2);
    expect(p.correctCount, 1);
    expect(p.hearts, 5);
    p.record(false);
    expect(p.xp, 2);
    expect(p.hearts, 4);
    expect(p.wrongCount, 1);
    // A wrong answer does NOT move the lesson on: the learner
    // retries the same exercise, so the index stays at 1.
    expect(p.index, 1);
  });

  test('DuoProgress: wrong answer on the LAST exercise can be retried — the lesson is NOT complete until it is answered correctly', () {
    final p = DuoProgress(total: 3, startingHearts: 5, xpPerExercise: 2);
    p.record(true); // exercise 1 correct
    p.record(true); // exercise 2 correct
    expect(p.index, 2); // on the last exercise
    p.record(false); // wrong on the last exercise
    expect(p.hearts, 4);
    expect(p.wrongCount, 1);
    expect(p.index, 2); // still on the last exercise, not past it
    expect(p.isComplete, isFalse);
    expect(p.isDone, isFalse);
    // Retry the same exercise and get it right: only then does
    // the lesson complete.
    p.record(true);
    expect(p.index, 3);
    expect(p.isComplete, isTrue);
    expect(p.correctCount, 3);
  });

  test('DuoProgress: 0 hearts fails the lesson, complete at 12', () {
    final p = DuoProgress(total: 12, startingHearts: 5, xpPerExercise: 2);
    for (var i = 0; i < 5; i++) {
      p.record(false);
    }
    expect(p.isFailed, isTrue);
    expect(p.isDone, isTrue);
    final q = DuoProgress(total: 12, startingHearts: 5, xpPerExercise: 2);
    for (var i = 0; i < 12; i++) {
      q.record(true);
    }
    expect(q.isComplete, isTrue);
    expect(q.xp, 24);
  });

  test('Translation language defaults to French and switches to Malagasy', () {
    final s = AppState();
    expect(s.translationLang, 'french');
    expect(s.useMalagasy, isFalse);
    s.chooseTranslationLang('malagasy');
    expect(s.translationLang, 'malagasy');
    expect(s.useMalagasy, isTrue);
    s.chooseTranslationLang('french');
    expect(s.useMalagasy, isFalse);
    s.chooseTranslationLang('klingon'); // invalid choice is ignored
    expect(s.translationLang, 'french');
  });

  test('Learn path: linear unlock, finishing a lesson opens the next', () async {
    final s = AppState();
    await s.loadLesson();
    expect(s.duoLessons.length, 10);
    // Nothing done: only lesson 1 is open, it is the next one.
    expect(s.isDuoLessonUnlocked(0), isTrue);
    expect(s.isDuoLessonUnlocked(1), isFalse);
    expect(s.nextDuoLessonIndex, 0);
    expect(s.isUnitComplete(1), isFalse);
    // Finish lesson 1: it is marked done and lesson 2 unlocks.
    s.completeDuoLesson(24, 12, 12);
    expect(s.isDuoLessonCompleted(0), isTrue);
    expect(s.isDuoLessonUnlocked(1), isTrue);
    expect(s.isDuoLessonUnlocked(2), isFalse);
    expect(s.nextDuoLessonIndex, 1);
    expect(s.isUnitComplete(1), isFalse);
    // Finish the rest of Unit 1: the crown is earned.
    for (var i = 1; i <= 4; i++) {
      s.selectDuoLesson(i);
      s.completeDuoLesson(24, 12, 12);
    }
    expect(s.isUnitComplete(1), isTrue);
    expect(s.isUnitComplete(2), isFalse);
    expect(s.nextDuoLessonIndex, 5);
  });

  test('Quests: 20 / 50 / 100 / 200 / 500 / 1000 XP milestones with progress', () {
    final s = AppState();
    expect(AppState.questTargets, [20, 50, 100, 200, 500, 1000]);
    expect(s.questDone(20), isFalse);
    expect(s.questProgress(20), 0);
    s.xp = 50;
    expect(s.questDone(20), isTrue);
    expect(s.questDone(50), isTrue);
    expect(s.questProgress(20), 1);
    expect(s.questDone(100), isFalse);
    expect(s.questProgress(100), 0.5);
    expect(s.questProgress(200), 0.25);
    expect(s.questProgress(500), 0.1);
    s.xp = 1000;
    expect(s.questDone(500), isTrue);
    expect(s.questDone(1000), isTrue);
  });

  test('Heart refill costs 10 XP and fails below 10', () {
    final s = AppState();
    s.xp = 9;
    expect(s.refillHeartsWithPoints(), isFalse);
    expect(s.xp, 9); // nothing spent
    s.xp = 10;
    expect(s.refillHeartsWithPoints(), isTrue);
    expect(s.xp, 0);
  });

  testWidgets('Quests screen shows the four quests and an honest leaderboard',
      (tester) async {
    final s = AppState();
    s.xp = 120;
    await tester.pumpWidget(MaterialApp(
        home: QuestsScreen(state: s, onExit: () {})));
    await tester.pumpAndSettle();
    expect(find.text('Earn 20 XP — Done!'), findsOneWidget);
    expect(find.text('Earn 100 XP — Done!'), findsOneWidget);
    expect(find.text('Earn 200 XP'), findsOneWidget);
    expect(find.text('Earn 1000 XP'), findsOneWidget);
    expect(find.text('120 / 200 XP'), findsOneWidget);
    // Leaderboard: only the learner, no invented players.
    expect(find.text('Leaderboard'), findsOneWidget);
    expect(find.textContaining('Just you for now'), findsOneWidget);
    expect(find.text('120 XP'), findsOneWidget);
  });

  testWidgets('Home path: locked lesson explains the lock, crowns shown',
      (tester) async {
    final s = AppState();
    await s.loadLesson();
    await tester.pumpWidget(MaterialApp(
        home: HomeScreen(
            state: s,
            onLesson: () {},
            onQuiz: () {},
            onReview: () {},
            onProfile: () {},
            onQuests: () {})));
    await tester.pumpAndSettle();
    expect(find.text('Unit 1 crown'), findsOneWidget);
    expect(find.text('Unit 2 crown'), findsOneWidget);
    expect(find.text('Quests & Leaderboard'), findsWidgets);
    // Lesson 2 is locked: tapping its list button says why.
    expect(find.text('Locked — finish Lesson 1 first'), findsOneWidget);
    await tapText(tester, 'Locked — finish Lesson 1 first');
    expect(find.text('Finish Lesson 1 first to unlock this one.'),
        findsOneWidget);
  });

  testWidgets('Finish screen shows hearts left and points gained',
      (tester) async {
    final s = AppState();
    await s.loadLesson();
    s.duoLesson = smallLesson(id: 'test-finish');
    await tester.pumpWidget(MaterialApp(
        home: LessonPlayerScreen(state: s, audio: LessonAudio(), onExit: () {})));
    await tester.pumpAndSettle();
    // 3 correct answers (option 0 is correct in every exercise).
    // After the last one the finish screen shows directly — there
    // is no Continue button on the last exercise.
    const options = ['One (a).', 'Two (a).', 'Three (a).'];
    for (var i = 0; i < options.length; i++) {
      await tapText(tester, options[i]);
      await tapText(tester, 'Check');
      // The mascot cheers a right answer.
      expect(find.text('Great job!'), findsOneWidget);
      if (i < options.length - 1) await tapContinue(tester);
    }
    await tester.pumpAndSettle();
    expect(find.text('Hearts left: 5 / 5'), findsOneWidget);
    expect(find.text('Points gained: +15 XP — once per lesson'), findsOneWidget);
  });

  testWidgets('Wrong answer on the LAST exercise can be retried — the lesson is NOT recorded complete until it is answered correctly',
      (tester) async {
    final s = AppState();
    await s.loadLesson();
    s.duoLesson = smallLesson(id: 'test-last-retry');
    await tester.pumpWidget(MaterialApp(
        home: LessonPlayerScreen(state: s, audio: LessonAudio(), onExit: () {})));
    await tester.pumpAndSettle();
    // Exercises 1 and 2 correct (option 0 is correct in every one).
    for (final option in ['One (a).', 'Two (a).']) {
      await tapText(tester, option);
      await tapText(tester, 'Check');
      await tapContinue(tester);
    }
    expect(s.xp, 0); // nothing recorded yet — the lesson is not done.
    // Wrong answer on the last exercise: the feedback bar offers
    // 'Try again' — NOT the finish screen, and no XP is recorded.
    await tapText(tester, 'Three (b).');
    await tapText(tester, 'Check');
    expect(find.text('Not quite. −1 heart'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.textContaining('Lesson complete'), findsNothing);
    expect(s.xp, 0);
    expect(s.completedDuoLessons, isEmpty);
    // Retry the same last exercise and answer correctly: only now
    // does the lesson complete and record +15 XP.
    await tapText(tester, 'Try again');
    await tapText(tester, 'Three (a).');
    await tapText(tester, 'Check');
    await tester.pumpAndSettle();
    expect(find.text('Hearts left: 4 / ${DuoProgress.maxHearts}'), findsOneWidget);
    expect(find.text('Points gained: +15 XP — once per lesson'), findsOneWidget);
    expect(s.xp, 15);
  });

  testWidgets('Out of hearts: 10-XP refill retries the lesson',
      (tester) async {
    final s = AppState();
    await s.loadLesson();
    s.xp = 60;
    // Correct answer is index 2, so option 0 is always wrong.
    // 6 exercises: 5 wrong answers empty the hearts before the
    // lesson can finish.
    s.duoLesson = smallLesson(id: 'test-hearts', correctIndex: 2, count: 6);
    await tester.pumpWidget(MaterialApp(
        home: LessonPlayerScreen(state: s, audio: LessonAudio(), onExit: () {})));
    await tester.pumpAndSettle();
    // 5 wrong answers: hearts 5 -> 0. A wrong answer shows the
    // 'Try again' button and retries the SAME question (retrying
    // costs no extra heart; the next wrong Check costs 1 heart).
    // After the 5th the out-of-hearts screen shows directly — there
    // is no feedback bar.
    for (var i = 0; i < 5; i++) {
      await tapText(tester, 'One (a).');
      await tapText(tester, 'Check');
      if (i < 4) {
        // The mascot encourages a wrong answer.
        expect(find.text('You can do it — keep going!'), findsOneWidget);
        await tapText(tester, 'Try again');
      }
    }
    await tester.pumpAndSettle();
    expect(find.text('Out of hearts.'), findsOneWidget);
    expect(find.text('Refill hearts — 10 XP'), findsOneWidget);
    await tapText(tester, 'Refill hearts — 10 XP');
    expect(s.xp, 50); // 60 - 10
    // The lesson restarts with 5 hearts: exercise 1 is back.
    expect(find.text('One.'), findsOneWidget);
    expect(find.text('Out of hearts.'), findsNothing);
  });

  testWidgets('Player shows Malagasy options after switching translation language',
      (tester) async {
    final s = AppState();
    await s.loadLesson();
    expect(s.duoLesson, isNotNull);
    s.chooseTranslationLang('malagasy');
    await tester.pumpWidget(MaterialApp(
        home: LessonPlayerScreen(state: s, audio: LessonAudio(), onExit: () {})));
    await tester.pumpAndSettle();
    // Exercise 1, Malagasy options: the first option is the Malagasy
    // welcome line, not the French one.
    expect(find.text("Salama! Tongasoa eto amin'ny kafe-nay. Inona no tianao?"), findsOneWidget);
    expect(find.text('Bonjour ! Bienvenue dans notre café. Que désirez-vous ?'), findsNothing);
    // The toggle shows Malagasy as the active choice.
    expect(find.text('Malagasy ✓'), findsOneWidget);
  });

  testWidgets('Player in French (default) shows the French options',
      (tester) async {
    final s = AppState();
    await s.loadLesson();
    await tester.pumpWidget(MaterialApp(
        home: LessonPlayerScreen(state: s, audio: LessonAudio(), onExit: () {})));
    await tester.pumpAndSettle();
    expect(find.text('Bonjour ! Bienvenue dans notre café. Que désirez-vous ?'), findsOneWidget);
    expect(find.text('French ✓'), findsOneWidget);
  });
}
