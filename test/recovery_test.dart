import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
  s.signUp('Test Learner', 'test@example.com');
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

/// Drives a Pro lesson to the Speak step (same flow as the user takes).
Future<void> goToSpeak(WidgetTester tester, AppState state) async {
  await tester.pumpWidget(MaterialApp(
      home: LessonPlayerScreen(
          state: state, audio: LessonAudio(), onExit: () {})));
  await tester.pumpAndSettle();
  await tapText(tester, 'Continue to words');
  await tapText(tester, 'Next word');
  await tapText(tester, 'Next word');
  await tapText(tester, 'Finish free teaser');
  await tapText(tester, 'Unlock Pro');
  // The Pay button sits below the fold in the scrollable Pro sheet:
  // scroll it into view first, or the tap misses and Pro never unlocks.
  await tester.ensureVisible(find.textContaining('Pay with MVola'));
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining('Pay with MVola'));
  // Mock payment waits 1s ("Contacting MVola..."): pump through it,
  // or the delayed unlock never fires (pumpAndSettle alone won't).
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  await tapText(tester, 'Continue from word 4');
  // From word 4: 4x "Next word" (4->5, 5->6, 6->7, 7->8); word 8's
  // button is "Finish words", so a 5th "Next word" would find nothing.
  for (var i = 0; i < 4; i++) {
    await tapText(tester, 'Next word');
  }
  await tapText(tester, 'Finish words');
  await tapText(tester, 'Continue to grammar');
  await tapText(tester, 'Continue to speaking');
  expect(find.text('Speak — listen and repeat'), findsOneWidget);
}

void main() {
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
      expect(find.text('Listen to the dialogue'), findsOneWidget);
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

  group('service recovery: failed payment', () {
    testWidgets('paywall explains the fix without leaving the sheet',
        (tester) async {
      final state = await loadState();
      await tester.pumpWidget(MaterialApp(
          home: LessonPlayerScreen(
              state: state, audio: LessonAudio(), onExit: () {})));
      await tester.pumpAndSettle();
      await tapText(tester, 'Continue to words');
      await tapText(tester, 'Next word');
      await tapText(tester, 'Next word');
      await tapText(tester, 'Finish free teaser');
      await tapText(tester, 'Unlock Pro');
      expect(find.text("Payment didn't work?"), findsOneWidget);

      await tapText(tester, "Payment didn't work?");
      expect(find.text('Payment help'), findsOneWidget);
      expect(find.textContaining('Check your MVola balance'), findsOneWidget);
      expect(find.textContaining('nothing is lost'), findsOneWidget);
      expect(find.textContaining('keep your mobile-money receipt'),
          findsOneWidget);
      // The fix is in the same screen: Try again collapses back to Pay.
      await tapText(tester, 'Try again');
      expect(find.text('Payment help'), findsNothing);
      expect(find.textContaining('Pay with MVola'), findsOneWidget);

      await tapText(tester, 'Not now');
      expect(find.text('You finished the free teaser.'), findsOneWidget);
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
      expect(find.text('No words yet. Do today\'s teaser first.'),
          findsOneWidget);
      expect(find.text("Start today's teaser"), findsOneWidget);
      await tapText(tester, "Start today's teaser");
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

  group('cohesion: one limit pattern everywhere', () {
    testWidgets('home, lesson, pro gate, profile share one badge',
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
      expect(find.text('FREE'), findsOneWidget);
      expect(find.text('Teaser 3 of 8 words'), findsOneWidget);
      expect(find.textContaining('tomorrow at 00:00'), findsOneWidget);

      await tester.pumpWidget(MaterialApp(
          home: ProfileScreen(state: state, audio: LessonAudio(), onExit: () {}, onVoice: () {})));
      await tester.pumpAndSettle();
      expect(find.text('FREE'), findsOneWidget);
      expect(find.text('Teaser 3 of 8 words'), findsOneWidget);
      expect(find.textContaining('tomorrow at 00:00'), findsOneWidget);

      // Pro state: same badge, Pro wording, everywhere.
      state.unlockProMock('MVola');
      await tester.pumpWidget(MaterialApp(
          home: HomeScreen(
              state: state,
              onLesson: () {},
              onQuiz: () {},
              onReview: () {},
              onProfile: () {})));
      await tester.pumpAndSettle();
      expect(find.text('PRO'), findsOneWidget);
      expect(find.text('Full lesson • All 8 words'), findsOneWidget);
    });
  });
}
