import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:justlanguage/screens/exam.dart';
import 'package:justlanguage/screens/home.dart';
import 'package:justlanguage/screens/lesson_player.dart';
import 'package:justlanguage/screens/quiz_review_profile.dart';
import 'package:justlanguage/services/app_state.dart';

/// Tim Gabe — "break it on purpose" tests.
/// Turn off Wi-Fi mid-flow, fail a payment, empty every list, deny the
/// mic: every failure state must be designed like a success screen —
/// what happened, what is safe, what to do next, in the same screen.
///
/// Rules for these tests: while a recorder timer is running, use manual
/// tester.pump(Duration) — never pumpAndSettle (the periodic timer
/// would never settle).

Future<AppState> loadState({bool pro = false}) async {
  final s = AppState();
  await s.loadLesson();
  expect(s.lesson, isNotNull, reason: 'lesson JSON must load for UI tests');
  await s.signUp('Test Learner', 'test@example.com');
  if (pro) s.unlockProMock('MVola');
  return s;
}

Future<void> tapText(WidgetTester tester, String label) async {
  // Buttons can sit below the fold in a scrollable column (the Lesson
  // Player's "Continue to words" is at y~2261 in a 600px viewport):
  // scroll them into view first, or the tap misses and nothing happens.
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

/// Answers one Duolingo option exercise correctly: tap the option,
/// Check, Continue.
Future<void> answerOption(WidgetTester tester, String correct) async {
  await tapText(tester, correct);
  await tapText(tester, 'Check');
  await tapText(tester, 'Continue');
}

/// Drives a Pro lesson to the Speak exercise (11 of 12), same flow
/// as the user takes: lesson load fail, daily quiz fail, speak recorder.
Future<void> goToSpeak(WidgetTester tester, AppState state) async {
  await tester.pumpWidget(MaterialApp(
      home: LessonPlayerScreen(
          state: state, audio: LessonAudio(), onExit: () {})));
  await tester.pumpAndSettle();
  await answerOption(tester, 'Bonjour ! Bienvenue dans notre café. Que désirez-vous ?');
  await answerOption(tester, "Je voudrais un café, s'il vous plaît.");
  for (final pair in [('coffee', 'café'), ('please', "s'il vous plaît"), ('would like', 'voudrais'), ('hello', 'Bonjour')]) {
    await tapText(tester, pair.$1);
    await tapText(tester, pair.$2);
  }
  await tapText(tester, 'Check');
  await tapText(tester, 'Continue');
  await tapText(tester, 'coffee');
  await tapText(tester, 'Check');
  await tapText(tester, 'Continue');
  await answerOption(tester, 'I would like a coffee, please.');
  await answerOption(tester, 'Yes, a little sugar, please. No milk, thank you.');
  await answerOption(tester, 'I would like a coffee, please.');
  for (final pair in [('sugar', 'sucre'), ('milk', 'lait'), ('how much', 'combien')]) {
    await tapText(tester, pair.$1);
    await tapText(tester, pair.$2);
  }
  await tester.tap(find.text('menu').first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('menu').last);
  await tester.pumpAndSettle();
  await tapText(tester, 'Check');
  await tapText(tester, 'Continue');
  await answerOption(tester, 'is');
  await answerOption(tester, 'Merci beaucoup.');
  expect(find.textContaining('Speak — listen and repeat'), findsOneWidget);
}

void main() {
  // Profile persistence uses SharedPreferences on the phone; in
  // tests the plugin has no platform, so use the in-memory mock
  // (otherwise getInstance() never answers and tests hang).
  setUpAll(() => SharedPreferences.setMockInitialValues({}));
  group('service recovery: lesson failed to load', () {
    testWidgets('lesson player shows recovery card, Try again reloads',
        (tester) async {
      final state = AppState(); // lesson never loaded -> null
      await tester.pumpWidget(MaterialApp(
          home: LessonPlayerScreen(
              state: state, audio: LessonAudio(), onExit: () {})));
      await tester.pumpAndSettle();
      expect(find.text('This lesson is being checked.'), findsOneWidget);
      expect(find.textContaining('nothing was lost'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Go to Review'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text('Listen and choose the correct meaning.'), findsOneWidget);
    });

    testWidgets('home shows the same recovery card', (tester) async {
      final state = AppState(); // lesson null
      // Home is stateless: rebuild it when the state notifies.
      await tester.pumpWidget(MaterialApp(
          home: AnimatedBuilder(
            animation: state,
            builder: (context, _) => HomeScreen(
                state: state,
                onLesson: () {},
                onQuiz: () {},
                onReview: () {},
                onProfile: () {}),
          )));
      await tester.pumpAndSettle();
      expect(find.text('This lesson is being checked.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text("Today's Lesson"), findsOneWidget);
    });

    testWidgets('daily quiz shows the same recovery card', (tester) async {
      final state = AppState();
      await tester.pumpWidget(MaterialApp(
          home: DailyQuizScreen(state: state, onExit: () {})));
      await tester.pumpAndSettle();
      expect(find.text('Daily Quiz is being checked.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text('Free, 5 questions, every day.'), findsOneWidget);
    });
  });

  group('design theater: speaking recorder never returns nothing', () {
    testWidgets('too-short recording shows the attempt + retry',
        (tester) async {
      final state = await loadState();
      await goToSpeak(tester, state);

      // Record for ~1s, then stop early.
      await tester.tap(
          find.text('Record — say the line (practice timer)').first);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Stop'));
      await tester.pump();
      expect(find.textContaining('Too short'), findsOneWidget);
      expect(find.textContaining('at least 3 seconds'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      // The attempt is not deleted: the waveform is still on screen.
      expect(find.text('I said it'), findsWidgets);

      // Retry returns to the idle recorder.
      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(find.text('Record — say the line (practice timer)').first,
          findsOneWidget);
    });

    testWidgets('3 seconds counts, evidence stays, Done can be undone',
        (tester) async {
      final state = await loadState();
      await goToSpeak(tester, state);

      await tester.tap(
          find.text('Record — say the line (practice timer)').first);
      for (var i = 0; i < 7; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(find.text('Recorded 3s ✓ — counts as practice.'),
          findsOneWidget);
      expect(find.text('Done ✓ — tap to undo'), findsOneWidget);

      // Undo: the line goes back to "I said it".
      await tester.tap(find.text('Done ✓ — tap to undo'));
      await tester.pump();
      expect(find.text('I said it'), findsWidgets);
    });

    testWidgets('mic help explains the fix in the same screen',
        (tester) async {
      final state = await loadState();
      await goToSpeak(tester, state);

      await tapText(tester, 'Microphone not working?');
      expect(find.text('Microphone help'), findsOneWidget);
      expect(find.textContaining('Settings'), findsOneWidget);
      expect(find.textContaining('progress is saved'), findsOneWidget);
      await tapText(tester, 'Try again');
      expect(find.text('Microphone help'), findsNothing);
    });
  });

  group('service recovery: exam prep payment', () {
    testWidgets('mock Papi payment unlocks Exam Prep; cancelling leaves it locked',
        (tester) async {
      final state = await loadState();
      await tester.pumpWidget(MaterialApp(
          home: ExamScreen(state: state, audio: LessonAudio(), onExit: () {})));
      await tester.pumpAndSettle();
      expect(find.text('My bookings'), findsOneWidget);
      expect(find.textContaining('Buy Exam Prep'), findsOneWidget);
      expect(state.examPrepUnlocked, isFalse);

      // Cancel: stays locked, with a clear message and a retry.
      await tester.ensureVisible(find.textContaining('Buy Exam Prep'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Buy Exam Prep'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(state.examPrepUnlocked, isFalse);
      expect(find.textContaining('still locked'), findsWidgets);

      // Pay (mock): unlocks only now.
      await tester.ensureVisible(find.textContaining('Buy Exam Prep'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Buy Exam Prep'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Pay with MVola'), findsOneWidget);
      await tester.ensureVisible(find.textContaining('Pay with MVola'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Pay with MVola'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(state.examPrepUnlocked, isTrue);
      expect(find.text('Exam Prep unlocked! ✓'), findsOneWidget);
      expect(find.text('Vocabulary for the Test'), findsOneWidget);
    });
  });

  group('empty lists + undo', () {
    testWidgets('empty review has a next step, not a dead end',
        (tester) async {
      final state = AppState(); // no lesson -> no words
      var exited = false;
      await tester.pumpWidget(MaterialApp(
          home: ReviewScreen(state: state, onExit: () => exited = true)));
      await tester.pumpAndSettle();
      expect(find.text('No words yet. Do today\'s lesson first.'),
          findsOneWidget);
      expect(find.text("Start today's lesson"), findsOneWidget);
      await tapText(tester, "Start today's lesson");
      expect(exited, isTrue);
    });

    testWidgets('marking a word can be undone', (tester) async {
      final state = await loadState(pro: true);
      await tester.pumpWidget(MaterialApp(
          home: ReviewScreen(state: state, onExit: () {})));
      await tester.pumpAndSettle();
      expect(find.text('Card 1 of 8'), findsOneWidget);
      await tapText(tester, 'Show meaning');
      await tapText(tester, 'I knew it');
      expect(find.text('Card 2 of 8'), findsOneWidget);
      expect(find.text('Word saved.'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Card 1 of 8'), findsOneWidget);
    });
  });

  group('cohesion: free lessons everywhere', () {
    testWidgets('home and profile both say all lessons are free',
        (tester) async {
      final state = await loadState();
      await tester.pumpWidget(MaterialApp(
          home: HomeScreen(
              state: state,
              onLesson: () {},
              onQuiz: () {},
              onReview: () {},
              onProfile: () {})));
      await tester.pumpAndSettle();
      expect(find.text('All lessons free • 12 exercises each'), findsOneWidget);
      expect(find.text('Exam — Duolingo English Test'), findsOneWidget);

      await tester.pumpWidget(MaterialApp(
          home: ProfileScreen(state: state, audio: LessonAudio(), onExit: () {}, onVoice: () {})));
      await tester.pumpAndSettle();
      expect(find.text('All lessons free'), findsOneWidget);
      expect(find.text('Exam — Duolingo English Test'), findsOneWidget);
      expect(find.text('Unlock Pro'), findsNothing);
    });
  });
}
