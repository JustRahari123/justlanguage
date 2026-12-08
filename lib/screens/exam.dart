import 'dart:async';
import 'package:flutter/material.dart';
import '../main.dart';
import '../services/app_state.dart';
import '../models/exam.dart';
import 'lesson_player.dart';

/// Exam section — Duolingo English Test (DET).
///
/// Order, locked 2026-12-07:
///   1. Practice test (mock DET, in-app, free). Practice only.
///   2. Exam Prep — one-time purchase (Papi mobile money, mock in
///      v0.1). Locked until the payment SUCCEEDS. A failed or
///      cancelled payment leaves it locked, with a retry button.
///   3. Book the real test — a booking REQUEST, later. The student
///      pays Duolingo directly at englishtest.duolingo.com, or a
///      voucher later if the owner supplies one. The paid product
///      in this build is Exam Prep access, NOT the voucher.
/// JustLanguage never claims to sell the test itself and never
/// invents a voucher code. Instructions are shown in the user's
/// translation language (French default, Malagasy optional).
class ExamScreen extends StatefulWidget {
  final AppState state;
  final LessonAudio audio;
  final VoidCallback onExit;
  const ExamScreen({super.key, required this.state, required this.audio, required this.onExit});
  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  AppState get s => widget.state;
  DetBookingType _selectedType = DetBookingType.single;

  @override
  void initState() {
    super.initState();
    s.addListener(_onStateChanged);
    if (s.examPrepUnits.isEmpty && s.examPrepError == null) {
      unawaited(s.loadExamPrep());
    }
  }

  @override
  void dispose() {
    s.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  String _t(String fr, String mg) => s.useMalagasy ? mg : fr;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: JLAppBar(title: _t('Exam — Duolingo English Test', 'Fanadinana — Duolingo English Test'), onBack: widget.onExit),
      body: SafeArea(
        child: JLPage(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                _t(
                  'Finish the free lessons first, then prepare for the real Duolingo English Test here. The practice test is free. Exam Prep is a one-time purchase. The real test is booked separately.',
                  'Vitao aloha ny lesona maimaim-poana, avy eo miomana amin\'ny tena Duolingo English Test eto. Maimaim-poana ny fanadinana fanao. Fividianana indray mandeha ny Exam Prep. Misaraka ny famandrihana ny tena fanadinana.',
                ),
                style: const TextStyle(fontSize: 16, height: 1.5),
              ),
              const SizedBox(height: 20),
              // 1. Practice test (free).
              _sectionHeader('1', 'Practice test', JLColors.blue),
              const SizedBox(height: 8),
              JLCard(tint: JLColors.blueLight, borderColor: JLColors.blue, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  _t(
                    'Try a mock test first — 10 questions, free, in the app. It shows how ready you are. This is practice only, not the real test and not an official score.',
                    'Andramo aloha ny fanadinana fanao — fanontaniana 10, maimaim-poana, ato amin\'ny app. Mampiseho ny fahavononanao izany. Fanao fotsiny ity, tsy ny tena fanadinana ary tsy naoty ofisialy.',
                  ),
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
                const SizedBox(height: 12),
                JLPrimaryButton(label: _t('Start practice test — free', 'Atombohy ny fanadinana fanao — maimaim-poana'), onPressed: () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => PracticeTestScreen(state: s, audio: widget.audio)));
                }),
              ])),
              const SizedBox(height: 20),
              // 2. Exam Prep (one-time purchase, locked until paid).
              _sectionHeader('2', 'Exam Prep', JLColors.orange),
              const SizedBox(height: 8),
              if (!s.examPrepUnlocked) ...[
                // Tim Gabe — service recovery: if Exam Prep failed to
                // load, say so and offer Try again in the same screen,
                // instead of silently showing a locked card.
                if (s.examPrepError != null && s.examPrepUnits.isEmpty) ...[
                  JLRecoveryCard(
                    title: 'Exam Prep is being checked.',
                    whatHappened: s.examPrepError!,
                    fixLabel: 'Try again',
                    onFix: () => s.loadExamPrep(),
                    altLabel: 'Back to Home',
                    onAlt: widget.onExit,
                  ),
                  const SizedBox(height: 12),
                ],
                JLCard(tint: JLColors.orangeLight, borderColor: JLColors.orange, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    _t(
                      'Exam Prep lessons for the Duolingo English Test: vocabulary, reading, listening & speaking, writing, and timed practice. Original mock exercises, Duolingo-style.',
                      'Lesona Exam Prep ho an\'ny Duolingo English Test: voambolana, famakiana, fihainoana sy fitenenana, fanoratana, ary fanazarana ara-potoana. Fanazarana fanao tany am-boalohany, amin\'ny fomba Duolingo.',
                    ),
                    style: const TextStyle(fontSize: 16, height: 1.5),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _t(
                      'One-time purchase — not a subscription. Pay once with Mobile Money, keep Exam Prep forever.',
                      'Fividianana indray mandeha — tsy famandrihana. Mandoa indray mandeha amin\'ny Mobile Money, dia anao mandrakizay ny Exam Prep.',
                    ),
                    style: const TextStyle(fontSize: 16, height: 1.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    examPrepPriceAr == null
                        ? _t('Price in Ar: to be set by the owner', 'Vidiny amin\'ny Ar: mbola hapetraky ny tompony')
                        : '$examPrepPriceAr Ar',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                  if (s.examPrepPaymentError != null) ...[
                    const SizedBox(height: 12),
                    Text(s.examPrepPaymentError!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
                  ],
                  const SizedBox(height: 12),
                  JLPrimaryButton(
                    label: _t('Buy Exam Prep — pay with Mobile Money (mock, no money taken)', 'Vidio ny Exam Prep — mandoa amin\'ny Mobile Money (fanao, tsy misy vola alaina)'),
                    onPressed: () async {
                      await _showExamPrepPaySheet();
                      if (mounted) setState(() {});
                    },
                  ),
                ])),
              ] else ...[
                JLCard(tint: JLColors.greenTint, borderColor: JLColors.green, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_t('Exam Prep unlocked! ✓', 'Voavaha ny Exam Prep! ✓'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: JLColors.greenDark)),
                  if (s.examPrepPaymentMethod != null)
                    Text('${_t('Paid with', 'Naloa tamin\'ny')} ${s.examPrepPaymentMethod} ${_t('(mock — no money taken)', '(fanao — tsy misy vola nalaina)')}'),
                  const SizedBox(height: 12),
                  JLPrimaryButton(label: _t('Timed practice — 10 questions, 5 minutes', 'Fanazarana ara-potoana — fanontaniana 10, 5 minitra'), onPressed: () {
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => PracticeTestScreen(state: s, audio: widget.audio, timed: true)));
                  }),
                ])),
                const SizedBox(height: 12),
                if (s.examPrepError != null)
                  JLRecoveryCard(
                    title: 'Exam Prep is being checked.',
                    whatHappened: s.examPrepError!,
                    fixLabel: 'Try again',
                    onFix: () => s.loadExamPrep(),
                    altLabel: 'Back to Home',
                    onAlt: widget.onExit,
                  ),
                ...s.examPrepUnits.map((unit) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: JLCard(tint: JLColors.greenTint, borderColor: JLColors.greenLight, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(unit.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: JLColors.greenDark)),
                        Text(unit.goal, style: const TextStyle(fontSize: 15, height: 1.5)),
                        Text('${unit.exercises.length} ${_t('exercises', 'fanazarana')}', style: const TextStyle(color: Colors.grey)),
                        const SizedBox(height: 12),
                        JLPrimaryButton(label: _t('Start', 'Atombohy'), onPressed: () {
                          Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => LessonPlayerScreen(
                              state: s,
                              audio: widget.audio,
                              duoOverride: unit.toDuoLessonData(),
                              onExit: () => Navigator.of(context).pop(),
                            ),
                          ));
                        }),
                      ])),
                    )),
              ],
              const SizedBox(height: 20),
              // 3. Book the real test (request — student pays Duolingo directly).
              _sectionHeader('3', 'Book the real test', JLColors.purple),
              const SizedBox(height: 8),
              JLCard(tint: JLColors.purpleLight, borderColor: JLColors.purple, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  _t(
                    'When you are ready, ask us to help you book the real Duolingo English Test. You pay Duolingo directly at englishtest.duolingo.com — not in this app. If the owner has a voucher for you later, it will appear here.',
                    'Rehefa vonona ianao, angataho izahay hanampy anao hamandrika ny tena Duolingo English Test. Mandoa mivantana amin\'ny Duolingo ianao ao amin\'ny englishtest.duolingo.com — tsy ato amin\'ny app. Raha manana voucher ho anao ny tompony any aoriana, dia hiseho eto izany.',
                  ),
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
                const SizedBox(height: 12),
                // Always visible, not only after a booking exists:
                // JustLanguage never sells the test itself.
                Text(
                  _t('JustLanguage does not sell the test itself.', 'JustLanguage dia tsy mivarotra ny fanadinana.'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                ...DetBookingType.values.map((type) {
                  final isSelected = _selectedType == type;
                  final price = type == DetBookingType.single ? '\$70 USD' : '\$118 USD';
                  final detail = type == DetBookingType.single
                      ? _t('1 test • Official price \$70', 'Fanadinana 1 • Vidiny ofisialy \$70')
                      : _t('2 tests • Official price \$118 (\$59 each — save \$22)', 'Fanadinana 2 • Vidiny ofisialy \$118 (\$59 isaky ny iray — mitsitsy \$22)');
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(type == DetBookingType.single ? 'Single test' : '2-test bundle', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                        Text(price, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                      ]),
                      Text(detail),
                      const SizedBox(height: 8),
                      isSelected
                          ? JLPrimaryButton(label: '✓ ${_t('Selected', 'Voafidy')}', onPressed: null)
                          : JLSecondaryButton(label: _t('Choose this', 'Safidio ity'), onPressed: () => setState(() => _selectedType = type)),
                    ]),
                  );
                }),
                JLPrimaryButton(label: _t('Request booking help', 'Angataho fanampiana amin\'ny famandrihana'), onPressed: () {
                  s.createBooking(_selectedType);
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t('Booking request sent. The owner will help you book. You pay Duolingo directly.', 'Voaray ny fangatahana famandrihana. Ny tompony no hanampy anao hamandrika. Mandoa mivantana amin\'ny Duolingo ianao.'))));
                }),
              ])),
              const SizedBox(height: 20),
              // My bookings.
              const Text('My bookings', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: JLColors.purpleDark)),
              const SizedBox(height: 8),
              if (s.bookings.isEmpty)
                const JLCard(
                  tint: JLColors.purpleLight,
                  borderColor: JLColors.purple,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('No booking yet.',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                      SizedBox(height: 4),
                      Text(
                          'Choose Single test or 2-test bundle above, then tap "Request booking help".',
                          style: TextStyle(fontSize: 15, height: 1.5)),
                    ],
                  ),
                ),
              ...s.bookings.map((b) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: JLCard(tint: JLColors.purpleLight, borderColor: JLColors.purple, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text('${b.id} • ${b.label}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                        Text(_statusLabel(b.status), style: const TextStyle(fontWeight: FontWeight.w900)),
                      ]),
                      const SizedBox(height: 4),
                      Text('Official price: \$${b.officialPriceUsd} USD'),
                      if (b.status == DetBookingStatus.voucherSent && b.voucherCode != null) ...[
                        const SizedBox(height: 8),
                        Text('${_t('Your voucher code:', 'Ny kaody voucher anao:')} ${b.voucherCode}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                        Text(_t('Enter this code at englishtest.duolingo.com when you pay.', 'Ampidiro ity kaody ity ao amin\'ny englishtest.duolingo.com rehefa mandoa.')),
                      ] else ...[
                        const SizedBox(height: 8),
                        Text(_t('You pay Duolingo directly at englishtest.duolingo.com. JustLanguage does not sell the test itself.', 'Mandoa mivantana amin\'ny Duolingo ianao ao amin\'ny englishtest.duolingo.com. JustLanguage dia tsy mivarotra ny fanadinana.'), style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ])),
                  )),
            ]),
          ),
        ),
      ),
    );
  }

  /// Numbered section header — a bright color chip + title.
  Widget _sectionHeader(String number, String title, Color color) => Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Center(
              child: Text(number,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 17)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(title,
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w900, color: color)),
          ),
        ],
      );

  String _statusLabel(DetBookingStatus status) => switch (status) {
        DetBookingStatus.requested => 'Requested',
        DetBookingStatus.paid => 'Paid',
        DetBookingStatus.voucherSent => 'Voucher sent',
      };

  /// Mock Papi payment sheet for Exam Prep — design only in v0.1.
  /// No live Papi call, no real money is taken. Exam Prep unlocks
  /// ONLY after a successful payment; cancelling leaves it locked.
  Future<void> _showExamPrepPaySheet() async {
    String method = 'MVola';
    bool processing = false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) => SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.viewInsetsOf(ctx).bottom),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_t('Buy Exam Prep', 'Vidio ny Exam Prep'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                Text(
                  examPrepPriceAr == null
                      ? _t('One-time purchase. Price in Ar: to be set by the owner.', 'Fividianana indray mandeha. Vidiny amin\'ny Ar: mbola hapetraky ny tompony.')
                      : '$examPrepPriceAr Ar — ${_t('one-time', 'indray mandeha')}',
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(_t('Mock payment in v0.1 — no money is taken.', 'Fandoavam-bola fanao amin\'ny v0.1 — tsy misy vola alaina.'), style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 16),
                ...['MVola', 'Orange Money', 'Airtel Money'].map((m) => RadioListTile<String>(title: Text(m), value: m, groupValue: method, activeColor: JLColors.green, onChanged: processing ? null : (v) => setSheet(() => method = v!))),
                const SizedBox(height: 8),
                if (processing)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text('Contacting your mobile money… please wait, do not close the app.', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                JLPrimaryButton(
                  label: processing ? 'Processing…' : 'Pay with $method (mock — no money taken)',
                  onPressed: processing
                      ? null
                      : () {
                          jlTapFeedback();
                          setSheet(() => processing = true);
                          Future<void>.delayed(const Duration(seconds: 1), () {
                            s.purchaseExamPrepMock(method);
                            Navigator.of(ctx).pop();
                          });
                        },
                ),
                const SizedBox(height: 8),
                JLSecondaryButton(
                  label: 'Not now',
                  onPressed: processing
                      ? null
                      : () {
                          s.cancelExamPrepPurchase();
                          Navigator.of(ctx).pop();
                        },
                ),
              ]),
            ),
          )),
    );
  }
}

/// Mock DET practice test — 10 original questions, in the app, free.
/// Practice only: the result is never presented as an official score.
/// With [timed] the test is timed: 5 minutes for all 10 questions.
class PracticeTestScreen extends StatefulWidget {
  final AppState state;
  final LessonAudio audio;
  final bool timed;
  const PracticeTestScreen({super.key, required this.state, required this.audio, this.timed = false});
  @override
  State<PracticeTestScreen> createState() => _PracticeTestScreenState();
}

class _PracticeTestScreenState extends State<PracticeTestScreen> {
  static const int timedSeconds = 300; // 5 minutes for the timed practice.
  int index = 0;
  int score = 0;
  int? selected;
  bool showAnswer = false;
  bool done = false;
  int secondsLeft = timedSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    widget.state.addListener(_onStateChanged);
    if (widget.state.practiceQuestions.isEmpty) {
      unawaited(widget.state.loadPractice());
    }
    if (widget.timed) {
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        setState(() {
          secondsLeft--;
          if (secondsLeft <= 0) {
            _timer?.cancel();
            done = true;
          }
        });
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.state.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  String get _timeText {
    final m = secondsLeft ~/ 60;
    final s = secondsLeft % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final qs = widget.state.practiceQuestions;
    if (widget.state.practiceError != null) {
      return Scaffold(
        appBar: JLAppBar(title: 'Practice test', onBack: () => Navigator.of(context).pop()),
        body: SafeArea(
          child: JLPage(
            child: JLScrollColumn(children: [
              JLRecoveryCard(
                title: 'The practice test is being checked.',
                whatHappened: 'The practice questions didn\'t load.',
                fixLabel: 'Try again',
                onFix: () => widget.state.loadPractice(),
                altLabel: 'Back to Exam',
                onAlt: () => Navigator.of(context).pop(),
              ),
            ]),
          ),
        ),
      );
    }
    if (qs.isEmpty) {
      return Scaffold(
        appBar: JLAppBar(title: 'Practice test', onBack: () => Navigator.of(context).pop()),
        body: const SafeArea(
          child: JLPage(
            child: JLScrollColumn(children: [
              JLLoadingState(message: 'Loading practice test…'),
            ]),
          ),
        ),
      );
    }
    if (done) {
      return Scaffold(
        appBar: JLAppBar(title: 'Practice test', onBack: () => Navigator.of(context).pop()),
        body: SafeArea(
          child: JLPage(
            child: JLScrollColumn(children: [
              Center(child: JLCelebration(xp: score * 2, title: 'Practice test done.')),
              const SizedBox(height: 16),
              Text('Practice score: $score / ${qs.length}', style: TextStyle(fontSize: jlFont(context, 26), fontWeight: FontWeight.w900)),
              if (widget.timed)
                Text(secondsLeft <= 0 ? 'Time is up — 5 minutes.' : 'Finished with $_timeText left.', style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(
                score == qs.length
                    ? 'Excellent! You are ready to book the real test.'
                    : (score >= 7 ? 'Good! Practise the words you missed, then book the real test.' : 'Good try! Do more lessons first, then try the practice test again.'),
                style: const TextStyle(fontSize: 16, height: 1.5),
              ),
              const SizedBox(height: 8),
              const Text('This is practice only — not the real test and not an official Duolingo score.', style: TextStyle(fontWeight: FontWeight.w700)),
              const Spacer(),
              JLPrimaryButton(label: 'Back to Exam', onPressed: () { jlTapFeedback(); Navigator.of(context).pop(); }),
            ]),
          ),
        ),
      );
    }
    final q = qs[index];
    return Scaffold(
      appBar: JLAppBar(title: 'Practice test ${index + 1} / ${qs.length}', onBack: () => Navigator.of(context).pop()),
      body: SafeArea(
        child: JLPage(
          child: JLScrollColumn(children: [
            Row(children: [
              const Expanded(child: Text('Mock test — practice only, not the real Duolingo English Test.', style: TextStyle(color: Colors.grey))),
              if (widget.timed) Text('⏱ $_timeText', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: JLColors.orangeDark)),
            ]),
            const SizedBox(height: 12),
            if (q.kind == 'listen' && q.audioText != null) ...[
              // Cohesion: the same big round speaker button as the
              // lesson player — one way to hear audio, everywhere.
              Row(children: [
                JLSpeakerButton(
                  playing: widget.audio.playingLabel == q.audioText,
                  onPressed: () => widget.audio.play(q.audioText!),
                  size: 56,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    widget.audio.playingLabel == q.audioText
                        ? 'Playing…'
                        : 'Tap the speaker to hear it',
                    style: const TextStyle(
                        color: JLColors.muted, fontWeight: FontWeight.w700),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
            ],
            Text(q.prompt, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            // Cohesion: answers exactly like a lesson exercise and
            // the Daily Quiz — pick an answer, Check, then feedback.
            ...List.generate(q.options.length, (i) {
              final state = !showAnswer
                  ? (selected == i
                      ? JLOptionState.selected
                      : JLOptionState.normal)
                  : (i == q.correctIndex
                      ? JLOptionState.correct
                      : (i == selected
                          ? JLOptionState.wrong
                          : JLOptionState.normal));
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: JLOptionButton(
                  label: q.options[i],
                  state: state,
                  onPressed: showAnswer
                      ? null
                      : () {
                          jlTapFeedback();
                          setState(() => selected = i);
                        },
                ),
              );
            }),
            if (!showAnswer) ...[
              const SizedBox(height: 4),
              JLPrimaryButton(
                label: 'Check',
                onPressed: selected == null
                    ? null
                    : () {
                        jlTapFeedback();
                        setState(() {
                          showAnswer = true;
                          if (selected == q.correctIndex) score++;
                        });
                      },
              ),
            ],
            if (showAnswer) ...[
              JLAnswerFeedback(
                correct: selected == q.correctIndex,
                child: JLCard(tint: selected == q.correctIndex ? JLColors.greenTint : JLColors.redLight, borderColor: selected == q.correctIndex ? JLColors.greenLight : JLColors.redLight, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(selected == q.correctIndex ? 'Correct!' : 'Correct answer: ${q.options[q.correctIndex]}', style: TextStyle(fontWeight: FontWeight.w800, color: selected == q.correctIndex ? JLColors.greenDark : JLColors.redDark)),
                  Text(q.explanation),
                ])),
              ),
              const SizedBox(height: 12),
              JLPrimaryButton(
                label: index == qs.length - 1 ? 'See result' : 'Next question',
                onPressed: () {
                  if (index == qs.length - 1) {
                    _timer?.cancel();
                    setState(() => done = true);
                  } else {
                    setState(() {
                      index++;
                      selected = null;
                      showAnswer = false;
                    });
                  }
                },
              ),
            ],
          ]),
        ),
      ),
    );
  }
}
