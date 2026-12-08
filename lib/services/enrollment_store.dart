import 'app_state.dart';

/// Enrolment + simulated payments for one course language at a
/// time (Split Plan A). Language and plan are enums inside this
/// store; the public [AppState] methods still take the same
/// `'english'` / `'french'` and `'starter'` / `'pro'` strings, and
/// an invalid value is silently ignored exactly as before.
///
/// A class is active ONLY after a successful (simulated) payment.
/// `track` stays as the legacy alias of the active course language.
/// Every payment path stays simulated with "Simulated payment — no
/// real money" copy; no real Papi call, no real money, ever.
class EnrollmentStore {
  final AppState state;
  EnrollmentStore(this.state);

  CourseEnrollment? enrollmentFor(String lang) =>
      state.enrollments[lang];

  bool isCourseActive(String lang) =>
      state.enrollments[lang]?.isActive ?? false;

  /// True when the learner has an active class to learn in. In
  /// fresh in-memory states (tests, before any sign-in) there is no
  /// enrolment yet, so the lesson screens still render — the gate
  /// lives in the app flow (new users are sent to enrolment before
  /// Home), not in the lesson widgets.
  bool get hasActiveCourse =>
      state.enrollments.values.any((e) => e.isActive);

  ClassPaymentState paymentStateFor(String lang) =>
      state.enrollments[lang]?.paymentState ?? ClassPaymentState.locked;

  String get activeCourseName =>
      state.activeCourseLang == 'french' ? 'French' : 'English';

  String get activePaymentLabel =>
      paymentStateLabel(paymentStateFor(state.activeCourseLang));

  void chooseCourseLanguage(String lang) {
    final language = CourseLanguage.tryFromCode(lang);
    if (language == null) return;
    state.mutate(() {
      state.activeCourseLang = language.code;
      state.track = language.code;
      state.enrollments.putIfAbsent(
          language.code, () => CourseEnrollment(language: language));
    });
  }

  /// Legacy alias of [chooseCourseLanguage]: same choice, same
  /// save. Kept because the auth flow and tests call it.
  void chooseTrack(String value) => chooseCourseLanguage(value);

  void choosePlan(String lang, String plan) {
    final language = CourseLanguage.tryFromCode(lang);
    final coursePlan = CoursePlan.tryFromCode(plan);
    if (language == null || coursePlan == null) return;
    state.mutate(() {
      final current = state.enrollments[language.code] ??
          CourseEnrollment(language: language);
      state.enrollments[language.code] =
          current.copyWith(plan: coursePlan);
      state.activeCourseLang = language.code;
      state.track = language.code;
    });
  }

  /// The one payment-state setter (review F-6): the four
  /// payment-state methods below are one-liners over this, instead
  /// of four copies of the same `copyWith(paymentState: …)` shape.
  void setPaymentState(String lang, ClassPaymentState paymentState,
      {String? method}) {
    final language = CourseLanguage.tryFromCode(lang);
    if (language == null) return;
    state.mutate(() {
      final current = state.enrollments[language.code] ??
          CourseEnrollment(language: language);
      state.enrollments[language.code] = current.copyWith(
          paymentState: paymentState, paymentMethod: method);
    });
  }

  /// Start a simulated Papi payment for a class. The state becomes
  /// pending; the class stays locked until [simulatePaymentResult]
  /// succeeds. No real money, no real Papi call — ever.
  void startPayment(String lang, String method) {
    if (!papiPaymentMethods.contains(method)) return;
    setPaymentState(lang, ClassPaymentState.pending, method: method);
  }

  /// Resolve the pending simulated payment. `succeed: false`
  /// simulates a failed payment: the class stays locked with a
  /// retry message. Only success activates the class.
  void simulatePaymentResult(String lang, {bool succeed = true}) {
    if (state.enrollments[lang] == null) return;
    setPaymentState(lang,
        succeed ? ClassPaymentState.successful : ClassPaymentState.failed);
  }

  void cancelPayment(String lang) {
    if (state.enrollments[lang] == null) return;
    setPaymentState(lang, ClassPaymentState.locked);
  }

  void enterGracePeriod(String lang) {
    if (state.enrollments[lang] == null) return;
    setPaymentState(lang, ClassPaymentState.gracePeriod);
  }

  /// Placement level for one class (chosen after payment, once per
  /// class). The global placement test stays once per account for
  /// the first class — see [AppState.completePlacement].
  void setClassPlacementLevel(String lang, String resultLevel) {
    final language = CourseLanguage.tryFromCode(lang);
    if (language == null) return;
    state.mutate(() {
      final current = state.enrollments[language.code] ??
          CourseEnrollment(language: language);
      state.enrollments[language.code] =
          current.copyWith(placementLevel: resultLevel);
      if (lang == state.activeCourseLang) state.level = resultLevel;
    });
  }

  bool classPlacementDone(String lang) =>
      state.enrollments[lang]?.placementLevel != null;
}
