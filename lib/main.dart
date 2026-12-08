import 'dart:async';
import 'package:flutter/material.dart';
import 'services/app_state.dart';
import 'widgets/premium.dart';
import 'screens/splash_auth.dart';
import 'screens/home.dart';
import 'screens/exam.dart';
import 'screens/quests.dart';
import 'screens/lesson_player.dart';
import 'screens/lesson_intro.dart';
import 'screens/quiz_review_profile.dart';
import 'screens/enrollment.dart';
export 'widgets/premium.dart';

void main() {
  // Startup safety (crash fix): the Flutter binding must exist before
  // anything touches platform channels or assets, and a startup error
  // must be reported, not a silent instant quit. runZonedGuarded
  // catches async startup errors; FlutterError.onError catches
  // framework errors; ErrorWidget.builder shows a readable message
  // instead of a red screen. None of these can fix a native crash,
  // but they stop a Dart startup error from killing the app silently.
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('JustLanguage startup error: ${details.exception}');
  };
  ErrorWidget.builder = (FlutterErrorDetails details) => const Material(
        color: Colors.white,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'JustLanguage could not open this screen.\n\n'
              'Please close the app and try again. '
              'If it keeps happening, use email and password to sign in.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, height: 1.5),
            ),
          ),
        ),
      );
  runZonedGuarded(
    () => runApp(const JustLanguageApp()),
    (Object error, StackTrace stack) {
      debugPrint('JustLanguage uncaught error: $error\n$stack');
    },
  );
}

class JustLanguageApp extends StatefulWidget {
  const JustLanguageApp({super.key});
  @override
  State<JustLanguageApp> createState() => _JustLanguageAppState();
}

class _JustLanguageAppState extends State<JustLanguageApp> {
  final AppState state = AppState();
  final LessonAudio audio = LessonAudio();

  @override
  void initState() {
    super.initState();
    state.loadLesson();
    state.loadPractice();
    state.loadExamPrep();
    state.addListener(() => setState(() {}));
    audio.addListener(() => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'JustLanguage',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        // Premium violet theme (Figma premium redesign, 2026-12-08):
        // white + charcoal base, royal violet primary.
        colorScheme: ColorScheme.fromSeed(seedColor: JLColors.violet, brightness: Brightness.light),
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: JLColors.ink, elevation: 0, centerTitle: true),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(backgroundColor: JLColors.violet, foregroundColor: Colors.white, disabledBackgroundColor: const Color(0xFFE9E7F2), disabledForegroundColor: const Color(0xFFAFAFAF), minimumSize: const Size.fromHeight(56), elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(backgroundColor: JLColors.lavenderFill, foregroundColor: JLColors.violet, minimumSize: const Size.fromHeight(56), side: const BorderSide(color: JLColors.line, width: 1), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: JLColors.line, width: 1)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: JLColors.line, width: 1)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: JLColors.violet, width: 2)),
          fillColor: JLColors.surface,
          filled: true,
        ),
        chipTheme: const ChipThemeData(backgroundColor: JLColors.violetTint, labelStyle: TextStyle(fontWeight: FontWeight.w700, color: JLColors.ink)),
      ),
      home: _Root(state: state, audio: audio),
      // Responsive: never let huge system text break a layout,
      // and never let tiny text become unreadable.
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: 0.85,
        maxScaleFactor: 1.3,
        child: child!,
      ),
    );
  }
}

/// Simple navigation state for v0.1 (no go_router yet — v0.2).
/// Flow is enforced and persisted per account:
/// - New account: Splash -> Auth -> Onboarding -> Placement
///   (placement test is for NEW users only) -> Track -> Home.
/// - Returning account: Splash restores the saved profile, then the
///   app opens straight to Home — no auth, no onboarding, no
///   placement test, ever again for that account.
/// - Logout + login with the same account restores the saved
///   profile (placement, progress, photo); the test never reappears.
class _Root extends StatefulWidget {
  final AppState state;
  final LessonAudio audio;
  const _Root({required this.state, required this.audio});
  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  String route = 'splash';
  late final Future<bool> _restoreFuture;

  @override
  void initState() {
    super.initState();
    // Load the last signed-in account (if any) while the splash
    // shows, so the first screen is already the right one.
    _restoreFuture = widget.state.restoreSession();
  }

  void go(String next) => setState(() => route = next);

  /// First screen after the splash, from the (restored) account.
  /// Paid model (2026-12-08): a signed-in learner with no active
  /// class goes to enrolment (course -> plan -> payment) before
  /// Home; a class activates only after a successful payment, and
  /// placement is then once per class. Returning learners with an
  /// active class go straight to Home.
  String _startRoute(AppState s) {
    if (!s.isLoggedIn) return 'auth';
    if (!s.onboardingDone) return 'onboarding';
    if (!s.hasActiveCourse) return 'course';
    if (!s.classPlacementDone(s.activeCourseLang) && !s.placementDone) {
      return 'placement';
    }
    return 'home';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    if (route == 'splash') {
      return SplashScreen(onDone: () async {
        // The splash lasts 2 seconds; the restore is local and
        // almost always done by then — but wait for it if not, so
        // a returning learner never flashes the auth screen.
        await _restoreFuture;
        if (mounted) go(_startRoute(s));
      });
    }
    if (!s.isLoggedIn) {
      return AuthScreen(state: s, onDone: () => go(_startRoute(s)));
    }
    if (route == 'onboarding' || !s.onboardingDone) {
      return OnboardingScreen(onDone: () {
        s.markOnboardingDone();
        go(s.placementDone ? 'home' : 'placement');
      });
    }
    if (route == 'course') {
      return ChooseCourseScreen(state: s, onDone: () => go('plan'));
    }
    if (route == 'plan') {
      return ChoosePlanScreen(state: s, onDone: () => go('payment'));
    }
    if (route == 'payment') {
      return PaymentScreen(
          state: s,
          onDone: () {
            if (s.isCourseActive(s.activeCourseLang)) {
              go(s.classPlacementDone(s.activeCourseLang) ||
                      s.placementDone
                  ? 'home'
                  : 'placement');
            } else {
              go('home');
            }
          });
    }
    if (route == 'courses') {
      return MyCoursesScreen(
          state: s,
          onExit: () => go('home'),
          onAddLanguage: () => go('plan'),
          onPay: () => go('payment'));
    }
    if (route == 'shop') {
      return ShopScreen(state: s, onExit: () => go('home'));
    }
    if (route == 'placement' || (!s.placementDone && !s.classPlacementDone(s.activeCourseLang))) {
      return PlacementScreen(state: s, onDone: () => go('track'));
    }
    if (route == 'track') {
      return TrackScreen(state: s, onDone: () => go('home'));
    }
    if (route == 'lesson_intro') {
      return LessonIntroScreen(state: s, onStart: () => go('lesson'), onExit: () => go('home'));
    }
    if (route == 'lesson') {
      return LessonPlayerScreen(state: s, audio: widget.audio, onExit: () => go('home'));
    }
    if (route == 'exam') {
      return ExamScreen(state: s, audio: widget.audio, onExit: () => go('home'));
    }
    if (route == 'quests') {
      return QuestsScreen(state: s, onExit: () => go('home'));
    }
    if (route == 'daily_quiz') {
      return DailyQuizScreen(state: s, onExit: () => go('home'));
    }
    if (route == 'review') {
      return ReviewScreen(state: s, onExit: () => go('home'));
    }
    if (route == 'profile') {
      return ProfileScreen(state: s, audio: widget.audio, onExit: () => go('home'), onVoice: () => go('voice'), onExam: () => go('exam'));
    }
    if (route == 'voice') {
      return VoiceSettingsScreen(audio: widget.audio, onExit: () => go('profile'));
    }
    return HomeScreen(state: s, onLesson: () => go('lesson_intro'), onQuiz: () => go('daily_quiz'), onReview: () => go('review'), onProfile: () => go('profile'), onExam: () => go('exam'), onQuests: () => go('quests'), onCourses: () => go('courses'), onShop: () => go('shop'));
  }
}

// Shared small widgets — colorful Duolingo-style, big tap targets.
class JLAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onBack;
  const JLAppBar({super.key, required this.title, this.onBack});
  @override
  Size get preferredSize => const Size.fromHeight(56);
  @override
  Widget build(BuildContext context) => AppBar(
        title: Text(title, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
        leading: onBack == null ? null : IconButton(icon: const Icon(Icons.arrow_back), onPressed: onBack),
      );
}

/// Responsive font size: slightly smaller on very small phones,
/// slightly larger on tablets. Never a fixed size that clips.
double jlFont(BuildContext context, double base) {
  final w = MediaQuery.sizeOf(context).width;
  if (w < 380) return base * 0.92;
  if (w >= 700) return base * 1.12;
  return base;
}

/// Scrollable column that still supports Spacer(): the content is at
/// least as tall as the viewport, and scrolls when it is taller
/// (small phone, landscape, large text). Use for every screen body
/// that is not already a SingleChildScrollView.
class JLScrollColumn extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  const JLScrollColumn({super.key, required this.children, this.padding = const EdgeInsets.all(24)});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: padding,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - padding.vertical),
            child: IntrinsicHeight(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
            ),
          ),
        ),
      );
}

/// Centers content on wide screens (tablet / landscape) at max 640px.
/// On phones it is full width — nothing changes there.
class JLPage extends StatelessWidget {
  final Widget child;
  const JLPage({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: child,
        ),
      );
}
