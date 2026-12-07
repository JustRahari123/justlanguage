# JustLanguage — MVP v0.1

**Status:** MVP v0.1 — working Flutter code + web preview. **NOT published to Play Store. $0 spent. No live Papi keys. No live Supabase keys.**

## What v0.1 does
- Auth always first: Sign Up / Login (name, email, password) + Continue with Google (mock in v0.1, real Supabase Google in v0.2). No skip button.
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
flutter build apk --debug   # debug APK for testing on a real phone
flutter build appbundle --release  # only for Play Store, after owner approval
```
Flutter was **not** available in the build environment, so `flutter analyze` / `flutter build apk` could **not** be run here. The code uses only the Flutter SDK (no third-party packages) to minimise compile risk. Run the commands above on a machine with Flutter 3.22+ to verify.

## How to test the web preview (no Flutter needed)
Open the JustLanguage web preview artifact (built from the same lesson JSON and the same flows). Tap through:
Auth (sign up with any name/email/password, or Continue with Google mock) → Onboarding → Placement → Choose English → Home → Start free teaser → Listen → Words 1–3 → Pro Gate → Unlock Pro (mock Papi) → continue from word 4 → Grammar → Speak → Quiz → Home → Daily Quiz → Review → Profile.

## Still missing for v0.2
- Real Supabase: Auth, Postgres, Storage, Edge Functions (freemium gate server-side, Antananarivo time).
- Real Papi: test mode first, then live only after owner approval + a real small test payment. No live keys in v0.1.
- Real audio: 27 MP3 files for A1-01 (dialogue slow/normal, 9 lines, 8 words, 8 example sentences). In v0.1 audio is simulated with a visible playing state; the text, translations and order are real.
- Lessons A1-02 to A1-60, A2, B1, Daily Forever system.
- Google Play Console account ($25 one-time, card only) + 12 testers / 14 days closed testing — only after owner approval.
