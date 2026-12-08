import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:justlanguage/main.dart';
import 'package:justlanguage/screens/home.dart';
import 'package:justlanguage/screens/lesson_player.dart';
import 'package:justlanguage/screens/quiz_review_profile.dart';
import 'package:justlanguage/screens/splash_auth.dart';
import 'package:justlanguage/screens/exam.dart';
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
  if (loggedIn) await s.signUp('Test Learner', 'test@example.com');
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
  // Profile persistence uses SharedPreferences on the phone; in
  // tests the plugin has no platform, so use the in-memory mock
  // (otherwise getInstance() never answers and tests hang).
  setUpAll(() => SharedPreferences.setMockInitialValues({}));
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

  group('responsive: home + full lesson at all sizes', () {
    for (final e in kSizes.entries) {
      testWidgets('${e.key}: home, full lesson, no overflow',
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

        // Lesson player: Duolingo-style exercises 1-4.
        await tester.pumpWidget(MaterialApp(
            home: LessonPlayerScreen(
                state: state, audio: LessonAudio(), onExit: () {})));
        await tester.pumpAndSettle();
        expectNoOverflow(tester);

        // Exercise 1 (listen): correct French option, Check, Continue.
        await tapText(tester, 'Bonjour ! Bienvenue dans notre café. Que désirez-vous ?');
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
        expectNoOverflow(tester);
        // Exercise 2 (translate EN->FR).
        await tapText(tester, "Je voudrais un café, s'il vous plaît.");
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
        expectNoOverflow(tester);
        // Exercise 3 (match): tap each English word, then its French pair.
        for (final pair in [('coffee', 'café'), ('please', "s'il vous plaît"), ('would like', 'voudrais'), ('hello', 'Bonjour')]) {
          await tapText(tester, pair.$1);
          await tapText(tester, pair.$2);
        }
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
        expectNoOverflow(tester);
        // Exercise 4 (fill in the word).
        await tapText(tester, 'coffee');
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
        expectNoOverflow(tester);
        // Exercises 5-10: translate back, listen, grammar, match, fill, translate.
        await tapText(tester, 'I would like a coffee, please.');
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
        await tapText(tester, 'Yes, a little sugar, please. No milk, thank you.');
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
        await tapText(tester, 'I would like a coffee, please.');
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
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
        await tapText(tester, 'is');
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
        await tapText(tester, 'Merci beaucoup.');
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
        // Exercise 11 (speak) and 12 (build the sentence).
        await tester.tap(find.text('I said it').first);
        await tester.pumpAndSettle();
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
        for (final word in ['I', 'would', 'like', 'a', 'coffee']) {
          await tapText(tester, word);
        }
        await tapText(tester, 'Check');
        // After the last exercise the player goes straight to the
        // completion screen — no 'See result' button in between.
        expect(find.textContaining('Lesson complete'), findsOneWidget);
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

        // Full lesson, free for everyone (no Pro gate any more):
        // exercises 1-12, then the result screen.
        await tester.pumpWidget(MaterialApp(
            home: LessonPlayerScreen(
                state: state, audio: LessonAudio(), onExit: () {})));
        await tester.pumpAndSettle();
        await tapText(tester, 'Bonjour ! Bienvenue dans notre café. Que désirez-vous ?');
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
        await tapText(tester, "Je voudrais un café, s'il vous plaît.");
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
        for (final pair in [('coffee', 'café'), ('please', "s'il vous plaît"), ('would like', 'voudrais'), ('hello', 'Bonjour')]) {
          await tapText(tester, pair.$1);
          await tapText(tester, pair.$2);
        }
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
        await tapText(tester, 'coffee');
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
        expectNoOverflow(tester);
        // Exercise 5 (translate FR->EN).
        await tapText(tester, 'I would like a coffee, please.');
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
        // Exercise 6 (listen).
        await tapText(tester, 'Yes, a little sugar, please. No milk, thank you.');
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
        // Exercise 7 (grammar: correct sentence).
        await tapText(tester, 'I would like a coffee, please.');
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
        expectNoOverflow(tester);
        // Exercise 8 (match). 'menu' appears twice (English + French):
        // tap the first for the English side, the last for the French side.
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
        // Exercise 9 (fill in the word).
        await tapText(tester, 'is');
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
        // Exercise 10 (translate EN->FR).
        await tapText(tester, 'Merci beaucoup.');
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
        expectNoOverflow(tester);
        // Exercise 11 (speak): "I said it" counts as practice.
        await tester.tap(find.text('I said it').first);
        await tester.pumpAndSettle();
        await tapText(tester, 'Check');
        await tapText(tester, 'Continue');
        // Exercise 12 (build the sentence, in order).
        for (final word in ['I', 'would', 'like', 'a', 'coffee']) {
          await tapText(tester, word);
        }
        await tapText(tester, 'Check');
        // After the last exercise the player goes straight to the
        // completion screen — no 'See result' button in between.
        expect(find.textContaining('Lesson complete'), findsOneWidget);
        expectNoOverflow(tester);

        // Daily quiz: pick an answer, Check, then Next — same flow
        // as a lesson exercise. All 5 questions, result screen.
        await tester.pumpWidget(
            MaterialApp(home: DailyQuizScreen(state: state, onExit: () {})));
        await tester.pumpAndSettle();
        for (var i = 0; i < 5; i++) {
          await tapText(tester, state.lesson!.dailyQuiz[i].options[0]);
          await tapText(tester, 'Check');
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

  group('responsive: exam + voice settings at all sizes', () {
    for (final e in kSizes.entries) {
      testWidgets('${e.key}: exam, practice test, voice, no overflow',
          (tester) async {
        await setSize(tester, e.value);
        final state = await loadState(loggedIn: true);
        await state.loadPractice();
        await state.loadExamPrep();

        // Exam screen: practice, Exam Prep (locked), booking.
        await tester.pumpWidget(MaterialApp(
            home: ExamScreen(state: state, audio: LessonAudio(), onExit: () {})));
        await tester.pumpAndSettle();
        expectNoOverflow(tester);
        // Open the pay sheet (scrolls) and close it. Scroll 'Not
        // now' into view first: on a short landscape screen it sits
        // below the fold and a blind tap hits the Pay button instead.
        await tester.ensureVisible(find.textContaining('Buy Exam Prep'));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Buy Exam Prep'));
        await tester.pumpAndSettle();
        expectNoOverflow(tester);
        await tapText(tester, 'Not now');
        expectNoOverflow(tester);

        // Practice test: pick an answer, Check, Next. Scroll the
        // option into view first: on a short landscape screen it
        // can sit below the fold and a blind tap misses.
        await tester.pumpWidget(MaterialApp(
            home: PracticeTestScreen(state: state, audio: LessonAudio())));
        await tester.pumpAndSettle();
        expectNoOverflow(tester);
        // Tap the first option by its text: tapping the option
        // widget by type can miss on a short landscape screen.
        await tapText(tester, state.practiceQuestions[0].options[0]);
        await tapText(tester, 'Check');
        await tapText(tester, 'Next question');
        expectNoOverflow(tester);

        // Voice settings: list loads (empty on test phones) with a
        // clear next step, no overflow.
        await tester.pumpWidget(MaterialApp(
            home: VoiceSettingsScreen(audio: LessonAudio(), onExit: () {})));
        await tester.pumpAndSettle();
        expectNoOverflow(tester);

        resetSize(tester);
      });
    }

    testWidgets('large text 1.3x at 360x640: exam + voice, no overflow',
        (tester) async {
      await setSize(tester, const Size(360, 640));
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      final state = await loadState(loggedIn: true);
      await state.loadPractice();
      await state.loadExamPrep();

      await tester.pumpWidget(MaterialApp(
          home: ExamScreen(state: state, audio: LessonAudio(), onExit: () {})));
      await tester.pumpAndSettle();
      expectNoOverflow(tester);

      await tester.pumpWidget(MaterialApp(
          home: VoiceSettingsScreen(audio: LessonAudio(), onExit: () {})));
      await tester.pumpAndSettle();
      expectNoOverflow(tester);

      resetSize(tester);
    });
  });
}
