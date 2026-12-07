import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:justlanguage/main.dart';
import 'package:justlanguage/screens/home.dart';
import 'package:justlanguage/screens/lesson_player.dart';
import 'package:justlanguage/screens/quiz_review_profile.dart';
import 'package:justlanguage/screens/splash_auth.dart';
import 'package:justlanguage/services/app_state.dart';

/// Responsive checks: every screen must render with NO overflow error
/// (RenderFlex overflow / clipped text) at every size below, in portrait
/// and landscape, with normal and large (1.3x) text, and with the
/// keyboard open on the auth form.
///
/// An overflow in a widget test surfaces as an exception, so
/// expect(tester.takeException(), isNull) is the assertion.
const Map<String, Size> kSizes = {
  'small phone 360x640': Size(360, 640),
  'normal phone 390x844': Size(390, 844),
  'large phone 430x932': Size(430, 932),
  'tablet 800x1280': Size(800, 1280),
  'phone landscape 844x390': Size(844, 390),
  'tablet landscape 1280x800': Size(1280, 800),
};

Future<AppState> loadState({bool pro = false, bool loggedIn = false}) async {
  final s = AppState();
  await s.loadLesson();
  expect(s.lesson, isNotNull, reason: 'lesson JSON must load for UI tests');
  if (loggedIn) s.signUp('Test Learner', 'test@example.com');
  if (pro) s.unlockProMock('MVola');
  return s;
}

Future<void> setSize(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  await tester.pump();
}

void resetSize(WidgetTester tester) {
  tester.view.resetPhysicalSize();
  tester.view.resetDevicePixelRatio();
  tester.view.viewInsets = FakeViewPadding.zero;
  tester.platformDispatcher.textScaleFactorTestValue = 1.0;
}

void expectNoOverflow(WidgetTester tester) {
  expect(tester.takeException(), isNull,
      reason: 'overflow / render error on this screen at this size');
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

void main() {
  group('responsive: splash, onboarding, auth at all sizes', () {
    for (final e in kSizes.entries) {
      testWidgets('${e.key}: splash + onboarding + auth, no overflow',
          (tester) async {
        await setSize(tester, e.value);

        // Splash (has an infinite progress animation: manual pumps only).
        await tester.pumpWidget(
            MaterialApp(home: SplashScreen(onDone: () {})));
        await tester.pump();
        expectNoOverflow(tester);
        await tester.pump(const Duration(seconds: 3));
        expectNoOverflow(tester);

        // Onboarding, all 3 slides.
        await tester.pumpWidget(
            MaterialApp(home: OnboardingScreen(onDone: () {})));
        await tester.pumpAndSettle();
        expectNoOverflow(tester);
        await tapText(tester, 'Next');
        expectNoOverflow(tester);
        await tapText(tester, 'Next');
        expectNoOverflow(tester);

        // Auth sign-up form + keyboard open on the password field.
        final state = AppState();
        await tester.pumpWidget(
            MaterialApp(home: AuthScreen(state: state, onDone: () {})));
        await tester.pumpAndSettle();
        expectNoOverflow(tester);
        await tester.tap(find.byType(TextField).last);
        tester.view.viewInsets = const FakeViewPadding(bottom: 320);
        await tester.pumpAndSettle();
        expectNoOverflow(tester);

        resetSize(tester);
      });
    }
  });

  group('responsive: home + free teaser + pro gate at all sizes', () {
    for (final e in kSizes.entries) {
      testWidgets('${e.key}: home, teaser, pro gate, no overflow',
          (tester) async {
        await setSize(tester, e.value);
        final state = await loadState(loggedIn: true);
        state.completePlacement('A1');
        state.chooseTrack('english');

        await tester.pumpWidget(MaterialApp(
            home: HomeScreen(
                state: state,
                onLesson: () {},
                onQuiz: () {},
                onReview: () {},
                onProfile: () {})));
        await tester.pumpAndSettle();
        expectNoOverflow(tester);

        // Lesson player: listen step.
        await tester.pumpWidget(MaterialApp(
            home: LessonPlayerScreen(
                state: state, audio: LessonAudio(), onExit: () {})));
        await tester.pumpAndSettle();
        expectNoOverflow(tester);

        // Words 1-3, then the Pro Gate.
        await tapText(tester, 'Continue to words');
        expectNoOverflow(tester);
        await tapText(tester, 'Next word');
        expectNoOverflow(tester);
        await tapText(tester, 'Next word');
        expectNoOverflow(tester);
        await tapText(tester, 'Finish free teaser');
        expect(find.text('You finished the free teaser.'), findsOneWidget);
        expectNoOverflow(tester);

        // Pro sheet opens and dismisses without overflow.
        await tapText(tester, 'Unlock Pro');
        expect(find.text('Not now'), findsOneWidget);
        expectNoOverflow(tester);
        await tapText(tester, 'Not now');
        expectNoOverflow(tester);

        resetSize(tester);
      });
    }
  });

  group('responsive: full flows at small phone and tablet', () {
    for (final size in [const Size(360, 640), const Size(800, 1280)]) {
      testWidgets('$size: placement, track, pro lesson, quiz, review, profile',
          (tester) async {
        await setSize(tester, size);
        final state = await loadState(loggedIn: true);

        // Placement: answer all 10 questions, reach the result screen.
        await tester.pumpWidget(
            MaterialApp(home: PlacementScreen(state: state, onDone: () {})));
        await tester.pumpAndSettle();
        for (var i = 0; i < 10; i++) {
          await tester.tap(find.byType(JLSecondaryButton).first);
          await tester.pumpAndSettle();
          await tapText(tester, 'Next');
          expectNoOverflow(tester);
        }
        expect(find.textContaining('Your level is'), findsOneWidget);
        expectNoOverflow(tester);

        // Track screen.
        await tester.pumpWidget(
            MaterialApp(home: TrackScreen(state: state, onDone: () {})));
        await tester.pumpAndSettle();
        expectNoOverflow(tester);
        await tapText(tester, 'Learn English');
        expectNoOverflow(tester);

        // Pro lesson: buy Pro in the sheet, continue from word 4,
        // grammar, speak, quiz, result.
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
        expect(find.text('Pro unlocked!'), findsOneWidget);
        expectNoOverflow(tester);
        await tapText(tester, 'Continue from word 4');
        expect(find.textContaining('Word 4 of 8'), findsOneWidget);
        // From word 4: 4x "Next word" (4->5, 5->6, 6->7, 7->8); word 8's
        // button is "Finish words", so a 5th "Next word" would find nothing.
        for (var i = 0; i < 4; i++) {
          await tapText(tester, 'Next word');
        }
        await tapText(tester, 'Finish words');
        await tapText(tester, 'Continue to grammar');
        expectNoOverflow(tester);
        await tapText(tester, 'Continue to speaking');
        expectNoOverflow(tester);
        await tester.tap(find.text('I said it').first);
        await tester.pumpAndSettle();
        await tapText(tester, 'Continue to quiz');
        expectNoOverflow(tester);
        for (var i = 0; i < 5; i++) {
          await tester.tap(find.byType(JLSecondaryButton).first);
          await tester.pumpAndSettle();
          await tapText(
              tester, i == 4 ? 'See result' : 'Next question');
          expectNoOverflow(tester);
        }
        expect(find.textContaining('Quiz result:'), findsOneWidget);
        expectNoOverflow(tester);

        // Daily quiz: all 5 questions, result screen.
        await tester.pumpWidget(
            MaterialApp(home: DailyQuizScreen(state: state, onExit: () {})));
        await tester.pumpAndSettle();
        for (var i = 0; i < 5; i++) {
          await tester.tap(find.byType(JLSecondaryButton).first);
          await tester.pumpAndSettle();
          await tapText(
              tester, i == 4 ? 'See result' : 'Next question');
          expectNoOverflow(tester);
        }
        expect(find.textContaining('Daily Quiz:'), findsOneWidget);
        expectNoOverflow(tester);

        // Review flashcards (Pro: all 8 words).
        await tester.pumpWidget(
            MaterialApp(home: ReviewScreen(state: state, onExit: () {})));
        await tester.pumpAndSettle();
        expectNoOverflow(tester);
        await tapText(tester, 'Show meaning');
        await tapText(tester, 'I knew it');
        expectNoOverflow(tester);

        // Profile.
        await tester.pumpWidget(
            MaterialApp(home: ProfileScreen(state: state, audio: LessonAudio(), onExit: () {}, onVoice: () {})));
        await tester.pumpAndSettle();
        expectNoOverflow(tester);

        resetSize(tester);
      });
    }
  });

  testWidgets('large text 1.3x at 360x640: home, lesson, auth, no overflow',
      (tester) async {
    await setSize(tester, const Size(360, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    final state = await loadState(loggedIn: true);
    state.completePlacement('A1');

    await tester.pumpWidget(MaterialApp(
        home: HomeScreen(
            state: state,
            onLesson: () {},
            onQuiz: () {},
            onReview: () {},
            onProfile: () {})));
    await tester.pumpAndSettle();
    expectNoOverflow(tester);

    await tester.pumpWidget(MaterialApp(
        home: LessonPlayerScreen(
            state: state, audio: LessonAudio(), onExit: () {})));
    await tester.pumpAndSettle();
    expectNoOverflow(tester);

    await tester.pumpWidget(
        MaterialApp(home: AuthScreen(state: AppState(), onDone: () {})));
    await tester.pumpAndSettle();
    expectNoOverflow(tester);

    resetSize(tester);
  });
}
