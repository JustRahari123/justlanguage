import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Real Google Sign-In for JustLanguage (google_sign_in package).
///
/// This is NOT a mock: it opens the real Google account picker on the
/// device and returns the real Google account the user chooses. It never
/// invents a user, and a cancelled or failed sign-in never logs anyone in.
///
/// LAZY — this is the crash fix for the release APK (v0.1.1):
/// a `GoogleSignIn` object is NEVER created at app startup. Creating it
/// eagerly (in the `AppState` constructor, i.e. before the first frame)
/// touches the Google Sign-In platform plugin on some devices / builds
/// and can kill the app before it ever opens, with no error shown.
/// Here the platform object is created only inside [signIn], i.e. only
/// after the user taps "Continue with Google", and creation itself is
/// inside try/catch so a failure is a message, never a crash.
/// [signOut] never creates the object at all when it was never used.
///
/// What it needs on a real phone (NOT done in code — setup, not code):
///   * Android: an OAuth client in a Google Cloud project for this app
///     (package com.justlanguage.app) with the release/debug SHA-1
///     fingerprint added. Without that, Google returns
///     "sign_in_failed" / "Developer Error" and sign-in fails with a
///     clear message — the app does not crash and email + password
///     still works.
///   * Web: a Web OAuth client ID. Pass it as [webClientId] (or set the
///     `google-signin-client_id` meta tag in web/index.html). Until a
///     real client ID is set, web Google sign-in fails with a clear
///     message and email + password still works.
/// No client ID is invented here. Do NOT paste a real client ID into
/// source control without the owner's approval.
class RealGoogleAuth {
  /// Placeholder, NOT a real client ID. It is treated as "not
  /// configured": it is never passed to GoogleSignIn.
  static const String webClientIdPlaceholder =
      'REPLACE_WITH_YOUR_WEB_CLIENT_ID.apps.googleusercontent.com';

  /// The real Web OAuth client ID, or null when it has not been set up.
  /// Pass a value ending in `.apps.googleusercontent.com` from the
  /// Google Cloud console. Leave null for Android-only use.
  final String? webClientId;

  /// Test-injected GoogleSignIn (tests pass a fake / null). Never
  /// created by the constructor — see the lazy note above.
  final GoogleSignIn? _injectedGoogleSignIn;

  /// The real platform object, created lazily on first sign-in only.
  GoogleSignIn? _googleSignIn;

  RealGoogleAuth({this.webClientId, GoogleSignIn? googleSignIn})
      : _injectedGoogleSignIn = googleSignIn;

  static String? _realClientId(String? value) {
    if (value == null) return null;
    final v = value.trim();
    if (v.isEmpty || v == webClientIdPlaceholder) return null;
    return v;
  }

  bool get isWebClientConfigured => _realClientId(webClientId) != null;

  /// Creates the platform GoogleSignIn object, lazily, on first use.
  /// Throws if the platform object cannot be created — callers must
  /// catch that and turn it into a failure message, never a crash.
  GoogleSignIn _getOrCreateSignIn() {
    final injected = _injectedGoogleSignIn;
    if (injected != null) return injected;
    return _googleSignIn ??= GoogleSignIn(
      scopes: const <String>['email', 'profile'],
      // Only a real client ID is passed. The placeholder (or null)
      // means "not configured" — GoogleSignIn then uses the
      // platform default, which on Android is the OAuth client
      // registered for this app, and on web fails cleanly.
      clientId: _realClientId(webClientId),
    );
  }

  /// Opens the real Google account picker.
  /// Returns success with the real name + email, or failure/cancelled
  /// with a message safe to show the user. Never logs anyone in.
  Future<GoogleSignInResult> signIn() async {
    try {
      final googleSignIn = _getOrCreateSignIn();
      final account = await googleSignIn.signIn();
      if (account == null) {
        return const GoogleSignInResult.cancelled();
      }
      final email = account.email.trim();
      if (email.isEmpty) {
        return const GoogleSignInResult.failure(
          'Google signed in but did not return an email address. '
          'Please try again or use email and password.',
        );
      }
      final name = account.displayName?.trim() ?? '';
      return GoogleSignInResult.success(
        name: name.isEmpty ? 'JustLanguage Learner' : name,
        email: email,
      );
    } on PlatformException catch (e) {
      final code = e.code.toLowerCase();
      if (code.contains('cancel')) {
        return const GoogleSignInResult.cancelled();
      }
      return GoogleSignInResult.failure(
        'Google sign-in failed (${e.code}). '
        'Check that this app is set up in Google Cloud, then try again '
        'or use email and password.',
      );
    } on MissingPluginException {
      // No Google Sign-In plugin on this platform/build (e.g. tests,
      // or a build without the plugin): fail cleanly, never fake a login.
      return const GoogleSignInResult.failure(
        'Google sign-in is not available on this device right now. '
        'Please use email and password instead.',
      );
    } catch (e) {
      final text = e.toString().toLowerCase();
      if (text.contains('cancel')) {
        return const GoogleSignInResult.cancelled();
      }
      return const GoogleSignInResult.failure(
        'Google sign-in is not available on this device right now. '
        'Please use email and password instead.',
      );
    }
  }

  /// Signs out of Google. Best effort — errors are ignored on purpose:
  /// local log-out must never fail because Google is unreachable.
  /// Never creates the platform object: if sign-in was never used,
  /// there is nothing to sign out of.
  Future<void> signOut() async {
    final googleSignIn = _injectedGoogleSignIn ?? _googleSignIn;
    if (googleSignIn == null) return;
    try {
      await googleSignIn.signOut();
    } catch (_) {
      // Intentionally ignored: local log-out still proceeds.
    }
  }
}

/// Result of a real Google sign-in attempt. No mock user is ever built.
class GoogleSignInResult {
  final bool success;
  final bool cancelled;

  /// The user-facing message when [success] is false.
  /// For a cancel it is a short "cancelled" note, never an error.
  final String message;

  /// Real Google display name (only when [success] is true).
  final String? name;

  /// Real Google email (only when [success] is true).
  final String? email;

  const GoogleSignInResult.success({required this.name, required this.email})
      : success = true,
        cancelled = false,
        message = '';

  const GoogleSignInResult.failure(this.message)
      : success = false,
        cancelled = false,
        name = null,
        email = null;

  const GoogleSignInResult.cancelled()
      : success = false,
        cancelled = true,
        message = 'Google sign-in was cancelled. '
            'You can try again or use email and password.',
        name = null,
        email = null;
}
