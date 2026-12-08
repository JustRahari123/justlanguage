/// Paid model for JustLanguage (locked 2026-12-08, superseding the
/// old free-lessons / Exam Prep-only model).
///
/// Flow: sign in -> choose a course language (English or French) ->
/// choose a plan (Starter or Pro) -> simulated Papi payment (mobile
/// money only, no cards) -> choose placement level -> class activates
/// ONLY after a successful payment.
///
/// Pricing (owner-set, in Malagasy ariary, per language / per class):
/// registration 10,000 Ar once per class, Starter 29,000 Ar/month,
/// Pro 59,000 Ar/month. Payments are SIMULATED in this build:
/// every payment screen/sheet says "Simulated payment — no real
/// money". No real Papi keys, no billing, no real money is taken.
///
/// Payment states per class: pending, failed (retry), successful,
/// grace-period, locked. A class stays locked until payment succeeds.
///
/// XP economy (locked 2026-12-08, from the Figma premium spec open
/// item 1): a finished lesson awards +15 XP ONCE per lesson
/// (replays award 0); in-lesson exercises still show +2 XP per
/// correct answer as the in-lesson score (DuoProgress) and practice /
/// quests keep +10 XP per correct challenge where the video rules
/// say so. The streak grows at most once per day.
library;

/// Price of one class, in Malagasy ariary.
class ClassPrice {
  final int registrationAr;
  final int monthlyAr;
  const ClassPrice({required this.registrationAr, required this.monthlyAr});
  int get firstPaymentAr => registrationAr + monthlyAr;
}

/// Owner-set pricing (2026-12-08). Registration is charged once per
/// class, on top of the first month of the chosen plan.
const int registrationFeeAr = 10000;
const int starterPriceAr = 29000;
const int proPriceAr = 59000;

/// Payment methods: Papi mobile money only. No cards, ever.
const List<String> papiPaymentMethods = [
  'MVola',
  'Orange Money',
  'Airtel Money',
];

ClassPrice priceForPlan(String plan) => plan == 'pro'
    ? const ClassPrice(registrationAr: registrationFeeAr, monthlyAr: proPriceAr)
    : const ClassPrice(registrationAr: registrationFeeAr, monthlyAr: starterPriceAr);

/// Payment state of one enrolled class.
enum ClassPaymentState {
  /// No payment started yet — the class is locked.
  locked,

  /// A (simulated) payment is in flight.
  pending,

  /// The (simulated) payment failed — the class stays locked, retry
  /// any time.
  failed,

  /// Payment succeeded — the class is active.
  successful,

  /// Payment lapsed but the class is still open for a short grace
  /// period; renew to stay active.
  gracePeriod,
}

String paymentStateLabel(ClassPaymentState s) => switch (s) {
      ClassPaymentState.locked => 'Locked — payment needed',
      ClassPaymentState.pending => 'Payment pending…',
      ClassPaymentState.failed => 'Payment failed — try again',
      ClassPaymentState.successful => 'Active',
      ClassPaymentState.gracePeriod => 'Grace period — renew soon',
    };

/// One enrolled class: a course language + a plan + its payment
/// state + the placement level chosen for that class.
class CourseEnrollment {
  final String language; // 'english' or 'french'
  final String plan; // 'starter' or 'pro'
  final ClassPaymentState paymentState;
  final String? paymentMethod;
  final String? placementLevel; // 'A1' / 'A2' / 'B1', per class

  const CourseEnrollment({
    required this.language,
    this.plan = 'starter',
    this.paymentState = ClassPaymentState.locked,
    this.paymentMethod,
    this.placementLevel,
  });

  bool get isActive =>
      paymentState == ClassPaymentState.successful ||
      paymentState == ClassPaymentState.gracePeriod;

  bool get isLocked => !isActive;

  CourseEnrollment copyWith({
    String? plan,
    ClassPaymentState? paymentState,
    String? paymentMethod,
    String? placementLevel,
  }) =>
      CourseEnrollment(
        language: language,
        plan: plan ?? this.plan,
        paymentState: paymentState ?? this.paymentState,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        placementLevel: placementLevel ?? this.placementLevel,
      );

  Map<String, dynamic> toJson() => {
        'language': language,
        'plan': plan,
        'paymentState': paymentState.name,
        'paymentMethod': paymentMethod,
        'placementLevel': placementLevel,
      };

  factory CourseEnrollment.fromJson(Map<String, dynamic> json) {
    ClassPaymentState state = ClassPaymentState.locked;
    final raw = json['paymentState'] as String?;
    if (raw != null) {
      for (final v in ClassPaymentState.values) {
        if (v.name == raw) state = v;
      }
    }
    return CourseEnrollment(
      language: (json['language'] as String?) ?? 'english',
      plan: (json['plan'] as String?) ?? 'starter',
      paymentState: state,
      paymentMethod: json['paymentMethod'] as String?,
      placementLevel: json['placementLevel'] as String?,
    );
  }
}

/// Streak freeze (Figma frame 30 / Shop): one freeze saves the
/// streak for one missed day. Sample price 30 points (XP) — labelled
/// as a sample / owner-set price wherever it is shown.
const int streakFreezePriceXp = 30;

/// A badge (Figma Progress screen). `reward` says what earns it.
class JLBadge {
  final String id;
  final String title;
  final String reward;
  const JLBadge({required this.id, required this.title, required this.reward});
}

const List<JLBadge> allBadges = [
  JLBadge(
      id: 'first_words',
      title: 'First words',
      reward: 'Finish your first lesson'),
  JLBadge(
      id: 'cafe_regular',
      title: 'Café regular',
      reward: 'Finish the café lesson (Lesson 1)'),
  JLBadge(
      id: 'streak_7',
      title: '7-day streak',
      reward: 'Learn 7 days in a row'),
  JLBadge(
      id: 'weekend_learner',
      title: 'Weekend learner',
      reward: 'Finish a lesson on a Saturday or Sunday'),
  JLBadge(
      id: 'perfect_lesson',
      title: 'Perfect lesson',
      reward: 'Finish a lesson with every answer correct'),
];

/// Mascot reminder examples (design only — no real push delivery,
/// no real notifications). Shown in settings when reminders are on.
const List<String> reminderExamples = [
  'Your book misses you! Just 5 minutes today?',
  'Ready for your café lesson? Your streak is waiting.',
  'One small lesson today keeps your streak alive!',
];

/// When reminders fire, in the design: ~23.5 hours after the last
/// lesson, so the learner is nudged just before the streak day ends.
const double reminderHoursAfterLastLesson = 23.5;
