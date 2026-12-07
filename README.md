# JustLanguage — MVP v0.1

**Status:** MVP v0.1 — working Flutter code + web preview. **NOT published to Play Store. $0 spent. No live Papi keys. No live Supabase keys.**

## What v0.1 does
- Auth always first: Sign Up / Login (name, email, password) + Continue with Google (real Google Sign-In — see "Google Auth" below). No skip button.
- Onboarding (3 slides), Placement Test (10 questions), Choose Track (English / French).
- Home / Today's Lesson: one big button — Start free teaser.
- Lesson Player for A1-01 "Ordering Coffee at a Cafe" (English track, French + Malagasy translations):
  - Step 1 Listen — full dialogue, Slow / Normal toggle, tap a line to hear it (audio simulated in v0.1 — real MP3 files are a v0.2 item; see below).
  - Step 2 Words — words 1–3 FREE, then Pro Gate. Words 4–8, Grammar, Speak, full Quiz are PRO ONLY.
  - Pro Gate after word 3. Mock Pro payment screen (MVola / Orange Money / Airtel Money — design only, no live payment). Buying Pro in the mock continues the *same* lesson from word 4.
- Daily Quiz — free, 5 questions from the teaser dialogue + first 3 words. One scored attempt per day (mock, local).
- Review — flashcards for teaser words (free) / all words (Pro).
- Profile / Pro — level, streak, XP, track switch, log out, Pro comparison.

## Locked freemium model (2026-12-07)
- **Free forever:** Daily Quiz (5 questions) + short teaser lesson (3 min: dialogue + first 3 words).
- **Pro:** full lesson (10–15 min, all 5 steps), unlimited lessons/day, unlimited review/speaking, offline.
- Lessons are general everyday situations only. No Madagascar-specific lesson content.

## Lesson data — not hard-coded UI
All lesson content lives in `lib/data/lesson_a1_01.json` with `free_teaser` / `pro_only` flags.
`lib/models/lesson.dart` validates it before rendering: exactly 8 words, 3 free + 5 pro, exactly 5 quiz questions, exactly 1 correct answer each, dialogue lines present.
If validation fails, the Lesson Player shows "This lesson is being checked. Try Review for now." and never crashes or shows a blank screen.

## How to run (once Flutter is installed)
```bash
cd ~/workspace/justlanguage/app
flutter pub get
flutter analyze
flutter run            # on a phone / emulator
flutter build apk --release --split-per-abi   # small test APKs (see below)
flutter build appbundle --release  # only for Play Store, after owner approval
```
Verified in the cloud with Flutter 3.22.0 / Dart 3.4.0:
`flutter analyze` 0 errors, `flutter test` 29/29 pass,
`flutter build web --release` succeeds. The test APKs are built by
GitHub Actions (see `.github/workflows/build-apk.yml`) because the
cloud VM blocks Java networking for Gradle.

## Test APKs — small release builds (not the old 152 MB debug APK)

The first debug APK was 152 MB and too slow to download. Measured
inside it: a debug-only Vulkan validation layer (236 MB uncompressed),
`libflutter.so` shipped 4 times (once per ABI), and a 35.8 MB debug
JIT blob. So the workflow now builds **release APKs, split per ABI**:
`flutter build apk --release --split-per-abi`, artifact
`justlanguage-release-apks`. Expected size is roughly 15–25 MB per
APK (about 6–7x smaller). Install **app-arm64-v8a-release.apk** on
most modern phones, app-armeabi-v7a-release.apk on older phones.

**Signing:** release is signed with the debug keys
(`android/app/build.gradle` sets `signingConfig = signingConfigs.debug`
for release). That is fine for installing on a test phone, but it is
**test-only — never for the Play Store**. A real Play release needs
its own keystore, created only when the owner approves launch.

## Google Auth

**Real, not a mock.** "Continue with Google" uses the `google_sign_in`
package (`^6.2.0`, resolved 6.2.2) — see `lib/services/google_auth.dart`
and `AppState.signInWithGoogle()` in `lib/services/app_state.dart`.
It opens the real Google account picker on the device and signs in with
the real Google account the user chooses (name + email, `email` and
`profile` scopes). While it waits the button says "Signing in with
Google…". If the user cancels, or Google fails, it shows a clear message
and logs nobody in — there is no mock Google user any more. Log out also
signs out of Google. Email + password still works as before.

**What still needs setup before Google sign-in works on a real phone**
(setup, not code — nothing here is invented, and no Google Cloud project
was created):
- **Android:** in a Google Cloud project, add an OAuth client for this
  app (package `com.justlanguage.app`) with the app's SHA-1 fingerprint
  (debug SHA-1 for testing, release SHA-1 for the Play Store build).
  Without it Google returns a sign-in failure and the app shows the
  error — it does not crash, and email + password still works.
- **Web:** a Web OAuth client ID is needed. Put the real value in
  `web/index.html` (`google-signin-client_id` meta tag) or pass it as
  `RealGoogleAuth(webClientId: '...apps.googleusercontent.com')`. The
  file currently holds only the placeholder
  `REPLACE_WITH_YOUR_WEB_CLIENT_ID.apps.googleusercontent.com`, which is
  treated as "not configured" and never sent to Google. Until a real
  client ID is set, web Google sign-in shows an error and email +
  password still works.
- **Not tested on a real phone yet.** The code, tests and web build are
  verified in the cloud; a real-phone Google sign-in still needs the
  OAuth setup above plus one test tap on a phone with a Google account.
- Google sign-in is **not yet linked to Supabase Auth** — accounts are
  still local in this version. Linking Google to Supabase is a v0.2 item.

## How to test the web preview (no Flutter needed)
Open the JustLanguage web preview artifact (built from the same lesson JSON and the same flows). Tap through:
Auth (sign up with any name/email/password, or Continue with Google — on web it shows the "not available" error until a real Web client ID is set; email + password works) → Onboarding → Placement → Choose English → Home → Start free teaser → Listen → Words 1–3 → Pro Gate → Unlock Pro (mock Papi) → continue from word 4 → Grammar → Speak → Quiz → Home → Daily Quiz → Review → Profile.

## Still missing for v0.2
- Real Supabase: Auth (including linking Google sign-in to Supabase), Postgres, Storage, Edge Functions (freemium gate server-side, Antananarivo time).
- Real Papi: test mode first, then live only after owner approval + a real small test payment. No live keys in v0.1.
- Real audio: 27 MP3 files for A1-01 (dialogue slow/normal, 9 lines, 8 words, 8 example sentences). In v0.1 audio is simulated with a visible playing state; the text, translations and order are real.
- Lessons A1-02 to A1-60, A2, B1, Daily Forever system.
- Google Play Console account ($25 one-time, card only) + 12 testers / 14 days closed testing — only after owner approval.
