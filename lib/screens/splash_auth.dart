import 'package:flutter/material.dart';
import '../main.dart';
import '../services/app_state.dart';
import '../widgets/illustrations.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onDone;
  const SplashScreen({super.key, required this.onDone});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(seconds: 2), widget.onDone);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: JLColors.green,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(color: JLColors.greenDark, offset: Offset(0, 4)),
                    ],
                  ),
                  child: const JLLogo(size: 96),
                ),
                const SizedBox(height: 16),
                Text('JustLanguage', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: jlFont(context, 36), fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                const Text('Learn English', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 24),
                const CircularProgressIndicator(color: Colors.white),
              ]),
            ),
          ),
        ),
      );
}

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onDone;
  const OnboardingScreen({super.key, required this.onDone});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int page = 0;
  final List<Map<String, String>> slides = const [
    {'title': 'Learn English', 'body': 'Real everyday situations. 10 minutes a day. One lesson, one goal.'},
    {'title': 'All lessons free', 'body': 'Daily quiz + full lessons with 12 quick exercises, free forever. No subscription.'},
    {'title': 'Exam: Duolingo English Test', 'body': 'Practise with a mock test, then book the real exam — Single \$70 or 2 tests \$118. Pay with Mobile Money.'},
  ];
  @override
  Widget build(BuildContext context) {
    final s = slides[page];
    return Scaffold(
      body: SafeArea(
        child: JLPage(
          child: JLScrollColumn(
            children: [
              const Row(children: [
                JLLogo(size: 32),
                SizedBox(width: 8),
                Text('JustLanguage', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: JLColors.green)),
              ]),
              const Spacer(),
              // Raroque L3: slides fade + slide instead of swapping
              // instantly, so the learner feels the page change.
              JLStepTransition(
                stepKey: page,
                child: Column(
                  children: [
                    const Center(child: JLMascot(size: 120)),
                    const SizedBox(height: 24),
                    Text(s['title']!, style: TextStyle(fontSize: jlFont(context, 30), fontWeight: FontWeight.w900)),
                    const SizedBox(height: 12),
                    Text(s['body']!, style: const TextStyle(fontSize: 18, height: 1.5)),
                  ],
                ),
              ),
              const Spacer(),
              Row(children: List.generate(3, (i) => Container(margin: const EdgeInsets.only(right: 6), width: page == i ? 28 : 10, height: 10, decoration: BoxDecoration(color: page == i ? JLColors.green : JLColors.greenLight, borderRadius: BorderRadius.circular(5))))),
              const SizedBox(height: 20),
              JLPrimaryButton(label: page == 2 ? 'Start' : 'Next', onPressed: () {
                if (page == 2) { widget.onDone(); } else { setState(() => page++); }
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class AuthScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback onDone;
  const AuthScreen({super.key, required this.state, required this.onDone});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool isSignUp = true;
  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  String? error;
  bool googleBusy = false;

  @override
  void dispose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final email = emailCtrl.text.trim();
    final pass = passCtrl.text;
    if (!email.contains('@') || email.isEmpty) { setState(() => error = 'Please enter a valid email.'); return; }
    if (pass.length < 6) { setState(() => error = 'Password must be at least 6 characters.'); return; }
    if (isSignUp && nameCtrl.text.trim().isEmpty) { setState(() => error = 'Please enter your name.'); return; }
    // Email/password auth is local in this version — v0.2 uses Supabase
    // Auth. No password is stored. Awaiting signUp loads the saved
    // profile for a returning email, so the next screen is already
    // right (a returning learner never sees onboarding or the
    // placement test again).
    await widget.state.signUp(isSignUp ? nameCtrl.text.trim() : 'JustLanguage Learner', email);
    if (mounted) widget.onDone();
  }

  /// Real Google Sign-In: shows "Signing in with Google…" while the
  /// Google account picker is open, signs in only on a real Google
  /// account, and shows the error if it fails or is cancelled.
  Future<void> signInWithGoogle() async {
    if (googleBusy) return;
    setState(() { googleBusy = true; error = null; });
    final result = await widget.state.signInWithGoogle();
    if (!mounted) return;
    setState(() => googleBusy = false);
    if (result.success) {
      widget.onDone();
    } else {
      setState(() => error = result.message);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        // Keyboard must never cover the inputs: the form scrolls
        // and the scaffold resizes when the keyboard opens.
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: JLPage(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Center(child: JLLogo(size: 72)),
                const SizedBox(height: 12),
                Text('JustLanguage', style: TextStyle(fontSize: jlFont(context, 28), fontWeight: FontWeight.w900, color: JLColors.green)),
              const SizedBox(height: 8),
              Text(isSignUp ? 'Create your account' : 'Welcome back', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              const Text('You need an account to learn. Your progress is saved to your account. There is no skip button.', style: TextStyle(fontSize: 15, height: 1.5)),
              const SizedBox(height: 24),
              if (isSignUp) ...[
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name', border: OutlineInputBorder())),
                const SizedBox(height: 12),
              ],
              TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder())),
              if (error != null) ...[const SizedBox(height: 12), JLInlineError(message: error!)],
              const SizedBox(height: 20),
              JLPrimaryButton(label: isSignUp ? 'Create account' : 'Log in', onPressed: submit),
              const SizedBox(height: 12),
              JLSecondaryButton(label: googleBusy ? 'Signing in with Google…' : 'Continue with Google', onPressed: googleBusy ? null : signInWithGoogle),
              const SizedBox(height: 8),
              const Center(child: Text('Google sign-in uses your Google account on this device. If this phone has no Google account or no Google Play Services, use email and password above.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.grey))),
              const SizedBox(height: 16),
              Center(
                child: TextButton(
                  onPressed: () => setState(() { isSignUp = !isSignUp; error = null; }),
                  child: Text(isSignUp ? 'Already have an account? Log in' : 'No account yet? Create one', style: const TextStyle(color: JLColors.green, fontWeight: FontWeight.w700)),
                ),
              ),
            ]),
          ),
        ),
        ),
      );
}

class PlacementScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback onDone;
  const PlacementScreen({super.key, required this.state, required this.onDone});
  @override
  State<PlacementScreen> createState() => _PlacementScreenState();
}

class _PlacementScreenState extends State<PlacementScreen> {
  int index = 0;
  int score = 0;
  int? selected;

  @override
  Widget build(BuildContext context) {
    final lesson = widget.state.lesson;
    if (lesson == null) {
      // Tim Gabe — service recovery: never a dead end. What happened,
      // what is safe, Try again + a way out (start at A1).
      return Scaffold(
        appBar: const JLAppBar(title: 'Placement Test', onBack: null),
        body: SafeArea(
          child: JLPage(
            child: JLScrollColumn(
              children: [
                JLRecoveryCard(
                  title: 'The placement test is being checked.',
                  whatHappened: widget.state.lessonError ??
                      'The test didn\'t load. This can happen when the lesson file is being updated.',
                  fixLabel: 'Try again',
                  onFix: () => widget.state.loadLesson(),
                  altLabel: 'Start at A1 instead',
                  onAlt: () {
                    widget.state.completePlacement('A1');
                    widget.onDone();
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }
    final questions = lesson.placementQuestions;
    if (index >= questions.length) {
      final level = score >= 8 ? 'B1' : (score >= 5 ? 'A2' : 'A1');
      return Scaffold(
        appBar: const JLAppBar(title: 'Your level'),
        body: SafeArea(
          child: JLPage(
            child: JLScrollColumn(
              children: [
                const Center(child: JLStar(size: 56)),
                const SizedBox(height: 16),
                Text('You scored $score / ${questions.length}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Text('Your level is $level.', style: TextStyle(fontSize: jlFont(context, 28), fontWeight: FontWeight.w900, color: JLColors.green)),
                const SizedBox(height: 12),
                const Text('This test is only for new learners — you take it once, and you never see it again.', style: TextStyle(fontSize: 16, height: 1.5)),
                const Spacer(),
                JLPrimaryButton(label: 'Start at $level', onPressed: () { jlTapFeedback(); widget.state.completePlacement(level); widget.onDone(); }),
                const SizedBox(height: 12),
                JLSecondaryButton(label: 'Start at A1 instead', onPressed: () { widget.state.completePlacement('A1'); widget.onDone(); }),
              ],
            ),
          ),
        ),
      );
    }
    final q = questions[index];
    return Scaffold(
      appBar: JLAppBar(title: 'Placement Test ${index + 1} / ${questions.length}'),
      body: SafeArea(
        child: JLPage(
          child: JLScrollColumn(
            children: [
              const Text('2 minutes. Choose the correct answer.', style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 16),
              Text(q.question, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 20),
              ...List.generate(q.options.length, (i) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: JLSecondaryButton(label: q.options[i], onPressed: () => setState(() => selected = i)),
                  )),
              const Spacer(),
              JLPrimaryButton(
                label: 'Next',
                onPressed: selected == null ? null : () {
                  if (selected == q.correctIndex) score++;
                  setState(() { index++; selected = null; });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TrackScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback onDone;
  const TrackScreen({super.key, required this.state, required this.onDone});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const JLAppBar(title: 'Choose your language'),
        body: SafeArea(
          child: JLPage(
            child: JLScrollColumn(
              children: [
                const Text('Start your English course', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                const Text('JustLanguage teaches English only. Translations are shown in French or Malagasy — your choice below.', textAlign: TextAlign.center),
                const SizedBox(height: 24),
                JLCard(tint: JLColors.purpleLight, borderColor: JLColors.purple, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Translation language', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: JLColors.purpleDark)),
                  const Text('Translations in lessons are shown in this language. You can switch later in Profile.'),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: state.useMalagasy ? JLSecondaryButton(label: 'French', onPressed: () => state.chooseTranslationLang('french')) : const JLPrimaryButton(label: 'French ✓', onPressed: null)),
                    const SizedBox(width: 8),
                    Expanded(child: state.useMalagasy ? const JLPrimaryButton(label: 'Malagasy ✓', onPressed: null) : JLSecondaryButton(label: 'Malagasy', onPressed: () => state.chooseTranslationLang('malagasy'))),
                  ]),
                ])),
                const SizedBox(height: 16),
                JLCard(tint: JLColors.greenTint, borderColor: JLColors.greenLight, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('English', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: JLColors.greenDark)), const Text('Explanations in French + Malagasy'), const SizedBox(height: 12), JLPrimaryButton(label: 'Learn English', onPressed: () { state.chooseTrack('english'); onDone(); })])),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      );
}
