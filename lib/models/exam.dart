/// Duolingo English Test (DET) Exam section for JustLanguage.
///
/// Business model (locked 2026-12-07, Exam Prep one-time purchase):
/// main lessons are FREE. After finishing them, the user can buy
/// Exam Prep access once (Papi mobile money, mock in v0.1); only a
/// successful payment unlocks the Exam Prep lessons. The real DET
/// booking is a separate later step — a booking request, the student
/// pays Duolingo directly, or a voucher later. The app never claims
/// to sell the test itself and never invents a voucher code.
///
/// Facts (do not invent others):
/// - Official DET price: $70 USD single, $118 for two tests ($59 each).
/// - Voucher codes are issued by Duolingo only to authorised partners
///   in its Global Partner Network, who buy in bulk at wholesale and
///   resell. An individual cannot buy a coupon from Duolingo directly.
/// - The real exam is taken at englishtest.duolingo.com, never in this app.
/// - The resale price in Ar is set by the OWNER only. Until the owner
///   sets it, the app shows the official USD price and says the Ar
///   price is to be set — it never invents an Ar price.
library;

import 'duo_exercise.dart';

enum DetBookingType { single, bundle }

enum DetBookingStatus { requested, paid, voucherSent }

/// A DET booking. `voucherCode` is null until the OWNER supplies a
/// real code — the app never generates one.
class DetBooking {
  final String id;
  final DetBookingType type;
  final DetBookingStatus status;
  final String? paymentMethod;
  final String? voucherCode;

  const DetBooking({
    required this.id,
    required this.type,
    this.status = DetBookingStatus.requested,
    this.paymentMethod,
    this.voucherCode,
  });

  int get testCount => type == DetBookingType.single ? 1 : 2;

  /// Official Duolingo English Test price in USD. This is the price
  /// Duolingo charges; the owner's resale price in Ar is separate
  /// and is set by the owner only (see [ownerPriceAr]).
  int get officialPriceUsd => type == DetBookingType.single ? 70 : 118;

  int get officialPricePerTestUsd => type == DetBookingType.single ? 70 : 59;

  String get label =>
      type == DetBookingType.single ? 'Single test' : '2-test bundle';

  DetBooking copyWith({
    DetBookingStatus? status,
    String? paymentMethod,
    String? voucherCode,
  }) =>
      DetBooking(
        id: id,
        type: type,
        status: status ?? this.status,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        voucherCode: voucherCode ?? this.voucherCode,
      );
}

/// The owner's Exam Prep price in Ar (one-time purchase). Null = the
/// owner has not set it yet. The app must show "price to be set by
/// the owner" in that case and must never invent a number.
const int? examPrepPriceAr = null;

/// One Exam Prep unit (a small Duolingo-style lesson for the DET).
/// Unlocked only after a successful one-time Exam Prep purchase.
class ExamPrepUnit {
  final String id;
  final String title;
  final String goal;
  final List<DuoExercise> exercises;

  const ExamPrepUnit({
    required this.id,
    required this.title,
    required this.goal,
    required this.exercises,
  });

  factory ExamPrepUnit.fromJson(Map<String, dynamic> j) => ExamPrepUnit(
        id: j['id'] as String,
        title: j['title'] as String,
        goal: j['goal'] as String,
        exercises: (j['exercises'] as List)
            .map((e) => DuoExercise.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  String? validate() {
    if (id.isEmpty || title.isEmpty || goal.isEmpty) {
      return 'Exam Prep unit is missing an id, title or goal.';
    }
    if (exercises.isEmpty) return 'Exam Prep unit $id has no exercises.';
    for (final e in exercises) {
      final error = e.validate();
      if (error != null) return error;
    }
    return null;
  }

  /// A prep unit plays in the same Duolingo-style player as a main
  /// lesson, with its own exercises.
  DuoLessonData toDuoLessonData() => DuoLessonData(
        lessonId: id,
        title: title,
        goal: goal,
        level: 'DET',
        theme: 0,
        targetLanguage: 'english',
        baseLanguage: 'french',
        freeExerciseCount: 0,
        startingHearts: 5,
        xpPerExercise: 2,
        dailyGoalXp: 20,
        exercises: exercises,
      );
}

/// Official test site — the only place the real exam is taken.
const String detOfficialSite = 'englishtest.duolingo.com';
const String detOfficialUrl = 'https://englishtest.duolingo.com';
/// Duolingo-style (choose / listen / fill). Never presented as the
/// real test or as an official score.
class DetPracticeQuestion {
  final String id;
  final String kind; // choose | listen | fill
  final String prompt;
  final String? audioText;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  const DetPracticeQuestion({
    required this.id,
    required this.kind,
    required this.prompt,
    this.audioText,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  factory DetPracticeQuestion.fromJson(Map<String, dynamic> j) =>
      DetPracticeQuestion(
        id: j['id'] as String,
        kind: j['kind'] as String,
        prompt: j['prompt'] as String,
        audioText: j['audio_text'] as String?,
        options: (j['options'] as List).map((e) => e.toString()).toList(),
        correctIndex: j['correct_index'] as int,
        explanation: j['explanation'] as String? ?? '',
      );

  String? validate() {
    if (id.isEmpty || prompt.isEmpty) return 'Practice question is missing an id or prompt.';
    if (kind != 'choose' && kind != 'listen' && kind != 'fill') {
      return 'Practice question $id has an unknown kind: $kind.';
    }
    if (options.length < 3 || options.length > 4) {
      return 'Practice question $id must have 3–4 options.';
    }
    if (correctIndex < 0 || correctIndex >= options.length) {
      return 'Practice question $id has a bad correct answer.';
    }
    if (kind == 'listen' && (audioText == null || audioText!.isEmpty)) {
      return 'Practice question $id is a listening question with no audio text.';
    }
    return null;
  }
}
