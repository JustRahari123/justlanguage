import 'dart:async';
import 'package:flutter/material.dart';
import '../main.dart';
import '../services/app_state.dart';

/// Paid-model screens (2026-12-08).
///
/// Flow: Choose a course (English or French) -> choose a plan
/// (Starter 29,000 Ar/month or Pro 59,000 Ar/month, + 10,000 Ar
/// registration per class) -> simulated Papi payment (mobile money
/// only: MVola / Orange Money / Airtel Money, no cards) -> placement
/// level -> the class activates ONLY after a successful payment.
///
/// Every payment surface says "Simulated payment — no real money".
/// No real Papi call, no real keys, no billing, no real money.
///
/// My Courses switches between enrolled English/French classes
/// (separate progress and subscription each) and offers "Add a
/// language". The Shop sells streak freezes for 30 points (sample
/// price, labelled as sample / owner-set).

const String simulatedPaymentLabel = 'Simulated payment — no real money';

class ChooseCourseScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback onDone;
  const ChooseCourseScreen({super.key, required this.state, required this.onDone});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const JLAppBar(title: 'Choose your language'),
        body: SafeArea(
          child: JLPage(
            child: JLScrollColumn(
              children: [
                const Text('Choose your course',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                const Text(
                    'Learn English or French — one class per language, each with its own plan, payment and progress.',
                    style: TextStyle(fontSize: 16, height: 1.5)),
                const SizedBox(height: 24),
                _courseCard(context, 'english', 'English',
                    'Everyday English, from A1. Explanations in French or Malagasy — your choice.'),
                const SizedBox(height: 16),
                _courseCard(context, 'french', 'French',
                    'Everyday French, from A1. Explanations in English or Malagasy — your choice.'),
                const SizedBox(height: 16),
                const Text(
                    'Each class: 10,000 Ar registration + your plan per month. You can add the other language later in My Courses.',
                    style: TextStyle(color: JLColors.muted, fontSize: 14)),
              ],
            ),
          ),
        ),
      );

  Widget _courseCard(
      BuildContext context, String lang, String name, String detail) {
    final enrolled = state.enrollmentFor(lang);
    final active = enrolled?.isActive ?? false;
    return JLCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text(name,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800))),
          if (active)
            const Text('Active ✓',
                style: TextStyle(
                    fontWeight: FontWeight.w800, color: JLColors.mintDark)),
        ]),
        const SizedBox(height: 4),
        Text(detail, style: const TextStyle(fontSize: 15, height: 1.5)),
        const SizedBox(height: 12),
        JLPrimaryButton(
          label: active
              ? 'Continue learning $name'
              : (enrolled == null ? 'Choose $name' : 'Continue enrolment — $name'),
          onPressed: () {
            state.chooseCourseLanguage(lang);
            onDone();
          },
        ),
      ]),
    );
  }
}

class ChoosePlanScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback onDone;
  const ChoosePlanScreen({super.key, required this.state, required this.onDone});

  @override
  Widget build(BuildContext context) {
    final lang = state.activeCourseLang;
    final name = state.activeCourseName;
    return Scaffold(
      appBar: JLAppBar(title: 'Choose your plan — $name'),
      body: SafeArea(
        child: JLPage(
          child: JLScrollColumn(
            children: [
              Text('Choose your $name plan',
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              const Text(
                  'One plan per language. Registration is 10,000 Ar once per class, on top of the first month.',
                  style: TextStyle(fontSize: 16, height: 1.5)),
              const SizedBox(height: 24),
              _planCard(context, lang, CoursePlan.starter, 'Starter',
                  'All lessons, daily quiz, review and quests.',
                  starterPriceAr),
              const SizedBox(height: 16),
              _planCard(context, lang, CoursePlan.pro, 'Pro',
                  'Everything in Starter, plus the AI Coach, extra speaking practice and personal review.',
                  proPriceAr),
              const SizedBox(height: 16),
              const Text('Payment is by mobile money only (MVola, Orange Money, Airtel Money). No cards.',
                  style: TextStyle(color: JLColors.muted, fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _planCard(BuildContext context, String lang, CoursePlan plan,
      String name, String detail, int monthlyAr) {
    final price = priceForPlan(plan);
    final selected = state.enrollmentFor(lang)?.plan == plan;
    return JLCard(
      borderColor: selected ? JLColors.violet : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text(name,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800))),
          Text('$monthlyAr Ar/month',
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 4),
        Text(detail, style: const TextStyle(fontSize: 15, height: 1.5)),
        const SizedBox(height: 8),
        Text(
            'First payment: ${price.registrationAr} Ar registration + $monthlyAr Ar = ${price.firstPaymentAr} Ar',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        JLPrimaryButton(
          label: selected ? '$name ✓ — continue to payment' : 'Choose $name',
          onPressed: () {
            state.choosePlan(lang, plan.code);
            onDone();
          },
        ),
      ]),
    );
  }
}

/// Simulated Papi payment for one class. The class activates ONLY
/// when the simulated payment succeeds; a failed payment leaves it
/// locked with a retry button. A "Simulate a failed payment" button
/// is shown on purpose, so the failure path can be checked.
class PaymentScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback onDone;
  const PaymentScreen({super.key, required this.state, required this.onDone});
  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String _method = 'MVola';
  bool _processing = false;
  String? _error;

  AppState get s => widget.state;

  void _pay({required bool succeed}) {
    final lang = s.activeCourseLang;
    setState(() {
      _processing = true;
      _error = null;
    });
    s.startPayment(lang, _method);
    Future<void>.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      s.simulatePaymentResult(lang, succeed: succeed);
      setState(() => _processing = false);
      if (succeed) {
        widget.onDone();
      } else {
        setState(() => _error =
            'Payment did not go through — your class is still locked. Please try again.');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = s.activeCourseLang;
    final name = s.activeCourseName;
    final enrollment = s.enrollmentFor(lang);
    final plan = enrollment?.plan ?? CoursePlan.starter;
    final price = priceForPlan(plan);
    final stateLabel = paymentStateLabel(s.paymentStateFor(lang));
    return Scaffold(
      appBar: JLAppBar(title: 'Payment — $name'),
      body: SafeArea(
        child: JLPage(
          child: JLScrollColumn(
            children: [
              const JLCard(
                child: Text(simulatedPaymentLabel,
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: JLColors.coralDark)),
              ),
              const SizedBox(height: 16),
              Text('Pay for your $name class',
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text('Plan: ${plan == CoursePlan.pro ? 'Pro' : 'Starter'}',
                  style: const TextStyle(fontSize: 16)),
              Text('Registration: ${price.registrationAr} Ar (once per class)',
                  style: const TextStyle(fontSize: 16)),
              Text('Plan: ${price.monthlyAr} Ar/month',
                  style: const TextStyle(fontSize: 16)),
              Text('Total due now: ${price.firstPaymentAr} Ar',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text('Status: $stateLabel',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              const Text('Pay with mobile money — no cards',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              ...papiPaymentMethods.map((m) => RadioListTile<String>(
                    title: Text(m),
                    value: m,
                    groupValue: _method,
                    activeColor: JLColors.violet,
                    onChanged: _processing
                        ? null
                        : (v) => setState(() => _method = v!),
                  )),
              if (_error != null) ...[
                const SizedBox(height: 8),
                JLInlineError(message: _error!),
              ],
              const SizedBox(height: 16),
              JLPrimaryButton(
                label: _processing
                    ? 'Processing…'
                    : 'Pay ${price.firstPaymentAr} Ar with $_method',
                onPressed: _processing ? null : () => _pay(succeed: true),
              ),
              const SizedBox(height: 12),
              JLSecondaryButton(
                label: 'Simulate a failed payment',
                onPressed: _processing ? null : () => _pay(succeed: false),
              ),
              const SizedBox(height: 12),
              JLSecondaryButton(
                label: 'Not now — keep class locked',
                onPressed: _processing
                    ? null
                    : () {
                        s.cancelPayment(lang);
                        widget.onDone();
                      },
              ),
              const SizedBox(height: 16),
              const Text(
                  'This is a simulated payment for testing the flow. No real money is taken, no real Papi account is used.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: JLColors.muted, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }
}

/// My Courses: switch between enrolled English/French classes —
/// each with separate progress and subscription — plus "Add a
/// language" when a language has no class yet.
class MyCoursesScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback onExit;
  final VoidCallback onAddLanguage;
  final VoidCallback onPay;
  const MyCoursesScreen(
      {super.key,
      required this.state,
      required this.onExit,
      required this.onAddLanguage,
      required this.onPay});

  @override
  Widget build(BuildContext context) {
    final s = state;
    return Scaffold(
      appBar: JLAppBar(title: 'My Courses', onBack: onExit),
      body: SafeArea(
        child: JLPage(
          child: JLScrollColumn(
            children: [
              const Text('My Courses',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              const Text(
                  'Each language is its own class, with its own plan, payment and progress.',
                  style: TextStyle(fontSize: 16, height: 1.5)),
              const SizedBox(height: 16),
              ...['english', 'french'].map((lang) {
                final name = lang == 'french' ? 'French' : 'English';
                final e = s.enrollmentFor(lang);
                final isCurrent = s.activeCourseLang == lang;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: JLCard(
                    borderColor: isCurrent ? JLColors.violet : null,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(
                                child: Text(name,
                                    style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800))),
                            if (isCurrent)
                              const Text('Current ✓',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: JLColors.mintDark)),
                          ]),
                          const SizedBox(height: 4),
                          if (e == null) ...[
                            const Text('No class yet for this language.',
                                style: TextStyle(fontSize: 15)),
                            const SizedBox(height: 12),
                            JLPrimaryButton(
                                label: 'Add a language — $name',
                                onPressed: () {
                                  s.chooseCourseLanguage(lang);
                                  onAddLanguage();
                                }),
                          ] else ...[
                            Text(
                                'Plan: ${e.plan == CoursePlan.pro ? 'Pro' : 'Starter'} • ${paymentStateLabel(e.paymentState)}',
                                style: const TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w700)),
                            if (e.placementLevel != null)
                              Text('Placement level: ${e.placementLevel}',
                                  style: const TextStyle(fontSize: 15)),
                            if (e.paymentMethod != null)
                              Text('Paid with ${e.paymentMethod} (simulated)',
                                  style: const TextStyle(fontSize: 14)),
                            const SizedBox(height: 12),
                            if (!e.isActive)
                              JLPrimaryButton(
                                  label: 'Pay to activate — $name',
                                  onPressed: () {
                                    s.chooseCourseLanguage(lang);
                                    onPay();
                                  })
                            else if (!isCurrent)
                              JLSecondaryButton(
                                  label: 'Switch to $name',
                                  onPressed: () {
                                    s.chooseCourseLanguage(lang);
                                    onExit();
                                  })
                            else
                              const Text(
                                  'This is your active class. Progress: see Home.',
                                  style: TextStyle(fontSize: 15)),
                          ],
                        ]),
                  ),
                );
              }),
              JLSecondaryButton(label: 'Back to Home', onPressed: onExit),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shop (Figma frame 30): streak freeze for 30 points — sample
/// price, labelled as sample / owner-set. One freeze saves the
/// streak for one missed day. Owned freezes are shown.
class ShopScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback onExit;
  const ShopScreen({super.key, required this.state, required this.onExit});

  @override
  Widget build(BuildContext context) {
    final s = state;
    return Scaffold(
      appBar: JLAppBar(title: 'Shop', onBack: onExit),
      body: SafeArea(
        child: JLPage(
          child: JLScrollColumn(
            children: [
              const Text('Shop',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              const Text('Spend the points (XP) you earn from lessons.',
                  style: TextStyle(fontSize: 16, height: 1.5)),
              const SizedBox(height: 16),
              JLCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(children: [
                        Text('❄',
                            style: TextStyle(
                                fontSize: 28, color: JLColors.violet)),
                        SizedBox(width: 8),
                        Expanded(
                            child: Text('Streak freeze',
                                style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800))),
                      ]),
                      const SizedBox(height: 8),
                      const Text(
                          'One freeze saves your streak for one missed day. It is used automatically the next time you miss a day.',
                          style: TextStyle(fontSize: 15, height: 1.5)),
                      const SizedBox(height: 8),
                      const Text('Price: $streakFreezePriceXp points (sample price — set by the owner)',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      Text('You own: ${s.streakFreezes} freeze${s.streakFreezes == 1 ? '' : 's'} • Your points: ${s.xp} XP',
                          style: const TextStyle(fontSize: 15)),
                      if (s.freezeUsed)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                              'Streak saved by your freeze — see Progress.',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: JLColors.mintDark)),
                        ),
                      const SizedBox(height: 12),
                      JLPrimaryButton(
                        label: s.xp >= streakFreezePriceXp
                            ? 'Buy a streak freeze — $streakFreezePriceXp points'
                            : 'Buy a streak freeze — $streakFreezePriceXp points (you have ${s.xp} XP)',
                        onPressed: s.xp >= streakFreezePriceXp
                            ? () {
                                if (s.buyStreakFreeze()) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              'Streak freeze bought! It will save your streak for one missed day.')));
                                }
                              }
                            : null,
                      ),
                    ]),
              ),
              const SizedBox(height: 16),
              JLSecondaryButton(label: 'Back to Home', onPressed: onExit),
            ],
          ),
        ),
      ),
    );
  }
}
