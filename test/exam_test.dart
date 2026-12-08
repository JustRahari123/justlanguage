import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:justlanguage/models/exam.dart';
import 'package:justlanguage/screens/exam.dart';
import 'package:justlanguage/services/app_state.dart';

void main() {
  // Profile persistence uses SharedPreferences on the phone; in
  // tests the plugin has no platform, so use the in-memory mock
  // (otherwise getInstance() never answers and tests hang).
  setUpAll(() => SharedPreferences.setMockInitialValues({}));
  test('Official DET prices are the researched ones — and nothing else is invented', () {
    const single = DetBooking(id: 'DET-1', type: DetBookingType.single);
    const bundle = DetBooking(id: 'DET-2', type: DetBookingType.bundle);
    expect(single.officialPriceUsd, 70);
    expect(bundle.officialPriceUsd, 118);
    expect(bundle.officialPricePerTestUsd, 59);
    expect(bundle.testCount, 2);
    expect(single.testCount, 1);
    // The Exam Prep price in Ar is NOT set by the owner yet — the app
    // must say so, never invent one.
    expect(examPrepPriceAr, isNull);
    expect(detOfficialSite, 'englishtest.duolingo.com');
    expect(detOfficialUrl, 'https://englishtest.duolingo.com');
  });

  test('Practice questions validate: 10 original questions, no official score claimed', () async {
    final raw = await File('lib/data/det_practice.json').readAsString();
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final questions = (data['questions'] as List)
        .map((e) => DetPracticeQuestion.fromJson(e as Map<String, dynamic>))
        .toList();
    expect(questions.length, 10);
    for (final q in questions) {
      expect(q.validate(), isNull, reason: q.id);
    }
    final allText = raw.toLowerCase();
    expect(allText.contains('official score'), isFalse);
  });

  test('Exam Prep units validate: 4 units, reading/listening/speaking/writing/vocabulary', () async {
    final raw = await File('lib/data/exam_prep.json').readAsString();
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final units = (data['units'] as List)
        .map((e) => ExamPrepUnit.fromJson(e as Map<String, dynamic>))
        .toList();
    expect(units.length, 4);
    expect(units.map((u) => u.id).toList(), ['prep-vocab', 'prep-reading', 'prep-listening', 'prep-writing']);
    for (final u in units) {
      expect(u.validate(), isNull, reason: u.id);
      expect(u.exercises.length, 3);
      // Every prep exercise carries its Malagasy translation too.
      for (final ex in u.exercises) {
        expect(ex.promptMg, isNotEmpty, reason: '${u.id}/${ex.id} prompt_mg');
        expect(ex.explanationMg, isNotEmpty, reason: '${u.id}/${ex.id} explanation_mg');
      }
      // A prep unit plays in the same Duolingo player as a main lesson.
      final duo = u.toDuoLessonData();
      expect(duo.exercises.length, 3);
      expect(duo.validate(), isNull);
    }
  });

  test('Exam Prep: locked by default, unlocks ONLY on successful payment', () {
    final s = AppState();
    expect(s.examPrepUnlocked, isFalse);
    // A failed payment never unlocks.
    s.purchaseExamPrepMock('MVola', succeed: false);
    expect(s.examPrepUnlocked, isFalse);
    expect(s.examPrepPaymentError, isNotNull);
    // Cancelling also leaves it locked.
    s.cancelExamPrepPurchase();
    expect(s.examPrepUnlocked, isFalse);
    // Only a successful payment unlocks.
    s.purchaseExamPrepMock('Orange Money', succeed: true);
    expect(s.examPrepUnlocked, isTrue);
    expect(s.examPrepPaymentMethod, 'Orange Money');
    expect(s.examPrepPaymentError, isNull);
  });

  test('DET booking is a request only — no payment taken in the app for the test', () {
    final s = AppState();
    final booking = s.createBooking(DetBookingType.bundle);
    expect(booking.status, DetBookingStatus.requested);
    expect(booking.voucherCode, isNull);
    // The student pays Duolingo directly; the app never takes money
    // for the test itself. Only a real owner-supplied code marks it
    // Voucher sent.
    s.supplyVoucher(booking.id, 'OWNER-CODE-123');
    expect(s.bookings.first.status, DetBookingStatus.voucherSent);
    expect(s.bookings.first.voucherCode, 'OWNER-CODE-123');
  });

  testWidgets('Exam screen: Exam Prep locked, price not invented, booking is a request',
      (tester) async {
    final s = AppState();
    await s.loadPractice();
    await s.loadExamPrep();
    expect(s.examPrepUnits.length, 4);
    await tester.pumpWidget(MaterialApp(
        home: ExamScreen(state: s, audio: LessonAudio(), onExit: () {})));
    await tester.pumpAndSettle();
    expect(find.text('Start practice test — free'), findsOneWidget);
    expect(find.textContaining('Exam Prep'), findsWidgets);
    expect(find.textContaining('to be set by the owner'), findsWidgets);
    expect(find.textContaining('\$70'), findsWidgets);
    expect(find.textContaining('\$118'), findsWidgets);
    expect(find.textContaining('does not sell the test itself'), findsOneWidget);
    expect(find.textContaining('englishtest.duolingo.com'), findsWidgets);
    // Locked: no prep unit can be started yet.
    expect(find.text('Vocabulary for the Test'), findsNothing);
    // Booking is a request, not a payment.
    expect(find.text('Request booking help'), findsOneWidget);
    expect(find.textContaining('Pay with MVola'), findsNothing);
  });

  testWidgets('Exam Prep: mock payment unlocks the prep units',
      (tester) async {
    final s = AppState();
    await s.loadPractice();
    await s.loadExamPrep();
    await tester.pumpWidget(MaterialApp(
        home: ExamScreen(state: s, audio: LessonAudio(), onExit: () {})));
    await tester.pumpAndSettle();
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
    expect(s.examPrepUnlocked, isTrue);
    expect(find.text('Exam Prep unlocked! ✓'), findsOneWidget);
    expect(find.text('Vocabulary for the Test'), findsOneWidget);
    expect(find.text('Timed practice — 10 questions, 5 minutes'), findsOneWidget);
  });

  testWidgets('Exam Prep: cancelling the payment leaves it locked, with a retry',
      (tester) async {
    final s = AppState();
    await s.loadPractice();
    await s.loadExamPrep();
    await tester.pumpWidget(MaterialApp(
        home: ExamScreen(state: s, audio: LessonAudio(), onExit: () {})));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.textContaining('Buy Exam Prep'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Buy Exam Prep'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(s.examPrepUnlocked, isFalse);
    expect(find.textContaining('still locked'), findsWidgets);
    expect(find.textContaining('Buy Exam Prep'), findsOneWidget);
  });

  testWidgets('Practice test: 10 questions, score at the end, practice-only note',
      (tester) async {
    final s = AppState();
    await s.loadPractice();
    await tester.pumpWidget(MaterialApp(
        home: PracticeTestScreen(state: s, audio: LessonAudio())));
    await tester.pumpAndSettle();
    for (var i = 0; i < 10; i++) {
      // Pick the first answer, Check, then Next — same flow as a
      // lesson exercise. Tap the option by its text: tapping the
      // option widget by type can miss on a short landscape screen.
      final option = s.practiceQuestions[i].options[0];
      await tester.ensureVisible(find.text(option));
      await tester.pumpAndSettle();
      await tester.tap(find.text(option));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Check'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();
      final nextLabel = i == 9 ? 'See result' : 'Next question';
      await tester.ensureVisible(find.text(nextLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(nextLabel));
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('Practice score:'), findsOneWidget);
    expect(find.textContaining('practice only'), findsOneWidget);
  });

  testWidgets('Timed practice shows a 5-minute countdown',
      (tester) async {
    final s = AppState();
    await s.loadPractice();
    await tester.pumpWidget(MaterialApp(
        home: PracticeTestScreen(state: s, audio: LessonAudio(), timed: true)));
    // Do NOT use pumpAndSettle here: the timed screen runs a live
    // 1-second periodic countdown timer, and pumpAndSettle waits for the
    // UI to go quiet — with a live timer it can keep pumping until its
    // 10-minute timeout and stall the whole CI run. Pump explicitly.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('5:00'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining('4:5'), findsOneWidget);
  });

  testWidgets('Exam screen in Malagasy shows Malagasy instructions',
      (tester) async {
    final s = AppState();
    await s.loadPractice();
    await s.loadExamPrep();
    s.chooseTranslationLang('malagasy');
    await tester.pumpWidget(MaterialApp(
        home: ExamScreen(state: s, audio: LessonAudio(), onExit: () {})));
    await tester.pumpAndSettle();
    expect(find.textContaining('tsy mivarotra ny fanadinana'), findsOneWidget);
  });
}
