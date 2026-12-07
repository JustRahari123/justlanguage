import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:justlanguage/models/duo_exercise.dart';
import 'package:justlanguage/screens/lesson_player.dart';
import 'package:justlanguage/services/app_state.dart';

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

void main() {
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

  test('DuoProgress: +2 XP per correct first try, wrong costs 1 heart', () {
    final p = DuoProgress(total: 12, startingHearts: 5, xpPerExercise: 2);
    p.record(true);
    expect(p.xp, 2);
    expect(p.correctCount, 1);
    expect(p.hearts, 5);
    p.record(false);
    expect(p.xp, 2);
    expect(p.hearts, 4);
    expect(p.wrongCount, 1);
    expect(p.index, 2);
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
