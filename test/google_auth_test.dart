import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:justlanguage/screens/splash_auth.dart';
import 'package:justlanguage/services/app_state.dart';

void main() {
  // Profile persistence uses SharedPreferences on the phone; in
  // tests the plugin has no platform, so use the in-memory mock
  // (otherwise getInstance() never answers and tests hang).
  setUpAll(() => SharedPreferences.setMockInitialValues({}));
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Startup safety: creating AppState / RealGoogleAuth touches no '
    'platform code and signOut without sign-in does nothing',
    () async {
      // Regression test for the release crash on open: the Google
      // platform object must be created lazily, only on sign-in tap.
      // Merely constructing the auth object (as AppState does at
      // startup) and signing out without ever signing in must be
      // cheap, synchronous-safe, and must not throw or call a plugin.
      final state = AppState();
      expect(state.isLoggedIn, isFalse);
      await state.googleAuth.signOut();
      expect(state.isLoggedIn, isFalse);
    },
  );

  test(
    'Google sign-in with no Google plugin (test environment) fails '
    'safely and does NOT log anyone in as a mock user',
    () async {
      final state = AppState();
      expect(state.isLoggedIn, isFalse);
      expect(state.userEmail, isNull);

      // In flutter test there is no Google Sign-In platform plugin, so
      // the real signIn() throws MissingPluginException internally.
      // It must be caught and reported as a failure — never a fake login.
      final result = await state.signInWithGoogle();

      expect(result.success, isFalse);
      expect(result.cancelled, isFalse);
      expect(result.message, contains('not available on this device'));
      expect(state.isLoggedIn, isFalse);
      expect(state.userEmail, isNull);
      expect(state.userName, isNull);
    },
  );

  testWidgets(
    'AuthScreen: tapping "Continue with Google" shows the signing-in '
    'state, then an error, and does not log the user in',
    (tester) async {
      final state = AppState();
      var done = false;
      await tester.pumpWidget(
        MaterialApp(
          home: AuthScreen(state: state, onDone: () => done = true),
        ),
      );

      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('mock'), findsNothing);

      await tester.tap(find.text('Continue with Google'));
      await tester.pump();
      expect(find.text('Signing in with Google…'), findsOneWidget);

      // The real GoogleSignIn call goes through a platform method
      // channel. In a widget test that channel has no plugin, so the
      // error is delivered as real async work: let real time run so
      // the failure completes, then settle the UI. Without runAsync
      // the fake-async test zone never delivers the platform error
      // and the screen would stay on "Signing in…" forever.
      await tester.runAsync(
        () async => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pumpAndSettle();
      expect(done, isFalse);
      expect(state.isLoggedIn, isFalse);
      expect(
        find.text(
          'Google sign-in is not available on this device right now. '
          'Please use email and password instead.',
        ),
        findsOneWidget,
      );
      // The button is usable again after the failure.
      expect(find.text('Continue with Google'), findsOneWidget);
    },
  );

  testWidgets(
    'AuthScreen: email + password sign-up still works without Google',
    (tester) async {
      final state = AppState();
      var done = false;
      await tester.pumpWidget(
        MaterialApp(
          home: AuthScreen(state: state, onDone: () => done = true),
        ),
      );

      await tester.enterText(find.byType(TextField).at(0), 'Aina');
      await tester.enterText(find.byType(TextField).at(1), 'aina@test.mg');
      await tester.enterText(find.byType(TextField).at(2), 'secret1');
      await tester.tap(find.text('Create account'));
      await tester.pump();

      expect(done, isTrue);
      expect(state.isLoggedIn, isTrue);
      expect(state.userEmail, 'aina@test.mg');
    },
  );
}
