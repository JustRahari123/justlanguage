# JustLanguage — Duolingo-Style Lesson Plan

**Status:** Locked by the user 2026-12-07 21:52 EAT — "Full lessons, same lessons and strategies as Duolingo."
**Language setup — LOCKED, English–French core PLUS Malagasy translation
choice (2026-12-07 21:55 EAT, superseding "English–French only"):**
- English is the target language, French is the base / instruction language.
- French is the target language, English is the base / instruction language.
- **PLUS Malagasy translations:** every word, sentence and exercise carries
  a Malagasy translation alongside the French one, in the lesson data.
- **The user chooses the translation language: French OR Malagasy** — at
  onboarding (Track screen) and later in Profile settings. Default:
  **French** (what already existed). The app shows the chosen translation;
  the user can switch it later, any time.
- **Malagasy is NOT a separate track or course.** It is a translation
  choice for the same English (and French) lessons. No English–Malagasy
  course, no French–Malagasy course.
- A1-01 is the first lesson with full Malagasy translations (reusing the
  correct Malagasy from the old dialogue view). Later lessons add Malagasy
  the same way — the data model requires it, so a lesson cannot ship a
  Duolingo exercise without its Malagasy translation. Malagasy is NOT
  written for all 180 lessons now.

**Originality:** All sentences, dialogues, words and distractors are original
JustLanguage content, written for this app. Nothing is copied from Duolingo —
no Duolingo lesson, sentence, or text is reproduced. Only its *pedagogy* is
followed: short bite-size exercises, one question at a time, instant
feedback, hearts, XP, streaks and a daily goal.

---

## 1. What "Duolingo-style" means here

Duolingo's strategy, in plain words:

1. **One small question at a time.** Never a long page of steps. The learner
   sees one exercise, answers it, gets the result at once, and moves on.
2. **Short lessons, ~5 minutes.** A lesson is 10–14 quick exercises, not a
   15-minute lecture. A learner can finish one on a bus.
3. **Teach inside the exercise.** New words appear first in a listening or
   matching exercise, then return in translation, then in a sentence you
   build yourself. No separate "learn words" chapter.
4. **Instant feedback, always.** Correct = green, XP, move on. Wrong = red,
   the correct answer is shown, a heart is lost, move on. Never a silent tap.
5. **Hearts (lives) make mistakes matter, but not fatal.** 5 hearts per
   lesson. A wrong answer costs 1 heart. 0 hearts ends the lesson — the
   learner tries again, progress and streak are safe.
6. **XP, streak and a daily goal make it a habit.** +2 XP per exercise
   answered correctly on the first try. Daily goal: 20 XP. Streak grows
   when the learner finishes a lesson or the daily quiz.
7. **Spaced return, not one-and-done.** The same word returns in different
   exercise types in the same lesson (listen → match → translate → build),
   and again in Review and the Daily Quiz.

What is **NOT** copied and **NOT** in scope: leagues, leaderboards, gems,
a shop, friends, stories, or Duolingo's exact lesson text, characters,
mascot or branding. JustLanguage keeps its own name and its own colorful
Duolingo-style design (bright green primary, a bright color per
section, chunky 3D buttons), and its own Female American English voice.

## 2. Lesson structure — one Duolingo-style lesson (~5 minutes)

One lesson = **12 exercises**, in a fixed teaching order:

| # | Type | What it teaches (A1-01 example) |
|---|---|---|
| 1 | Listen & choose | Hear "Hello! Welcome to our cafe…" → pick the French meaning |
| 2 | Translate EN → FR | "I would like a coffee, please." → French |
| 3 | Match word pairs | coffee / please / would like / hello ↔ café / s'il vous plaît / voudrais / bonjour |
| 4 | Fill in the missing word | "I would like a ___, please." → coffee |
| 5–12 | Translate back, listen, grammar, match, fill, translate, speak, build | The full lesson continues — all exercises are free |
| 5 | Translate FR → EN | "Je voudrais un café, s'il vous plaît." → English |
| 6 | Listen & choose | Hear Anna's sugar/milk line → pick what she said |
| 7 | Choose the correct sentence | Grammar: "I would like + a/an + noun" |
| 8 | Match word pairs | sugar / milk / menu / how much ↔ sucre / lait / menu / combien |
| 9 | Fill in the missing word | "How much ___ it?" → is |
| 10 | Translate EN → FR | "Thank you very much." → "Merci beaucoup." |
| 11 | Speak / shadow | Listen to "Hello! I would like a coffee, please." and say it |
| 12 | Build the sentence (word order) | Tap I / would / like / a / coffee in the right order |

- **All 12 exercises are free for every user.** There is no teaser
  cut-off and no Pro gate (removed 2026-12-07 — see Section 9). The
  first 4 exercises still teach the dialogue + the first 3 words
  (coffee, please, would like); exercises 5–12 continue the same lesson.
- **Time:** ~5 minutes for a full lesson.
- **XP:** +2 per exercise correct on the first try, max 24 XP per lesson.
  Daily goal 20 XP = one full lesson (24 XP) or a lesson + daily quiz.

## 3. Exercise types (the engine — every future lesson reuses them)

| Type | ID | How it works | Audio |
|---|---|---|---|
| Listen & choose | `listen_choose` | Play the English sentence (Female American English TTS, slow by default), pick the right translation / sentence from 4 options | TTS, slow 0.5x / normal 1.0x |
| Translate EN → FR | `translate_en_fr` | English prompt, pick the French translation from 4 options | Optional play button |
| Translate FR → EN | `translate_fr_en` | French prompt, pick the English translation from 4 options | Optional play button (English options) |
| Match word pairs | `match` | 4 English words + 4 French words, tap a pair; all 4 pairs must match. A wrong pair counts as a mistake for that exercise | Tap a word to hear it |
| Fill in the missing word | `fill_blank` | A sentence with `___`, pick the missing word from 3–4 options | Prompt can be played |
| Choose the correct sentence | `choose_sentence` | One grammar point, pick the one correct sentence from 3 options | — |
| Speak / shadow | `speak` | Listen to the line, say it out loud (practice timer + "I said it"). No heart is lost — speaking is practice | TTS line |
| Build the sentence | `word_order` | Tap the words in the correct order to build the sentence | Tap a word to hear it |

Every exercise has: a prompt, options (or pairs / word bank), exactly one
correct answer, an explanation shown after answering, and XP 2. Distractors
are always real words/sentences from the same lesson — never nonsense.

## 4. Gamification

- **Hearts:** 5 per lesson. Wrong answer = −1 heart. 0 hearts = lesson ends
  ("Out of hearts — try again"), XP/streak/words already earned are safe.
- **XP:** +2 per exercise correct on the first try. Wrong = 0 XP for that
  exercise. Lesson completion screen shows XP earned, correct count, and
  progress to the 20 XP daily goal.
- **Streak:** +1 day when a lesson or the daily quiz is finished, same as before.
- **Level progress:** progress bar = exercise number / 12. No levels are
  renamed — A1/A2/B1 and the 12 themes stay exactly as in CURRICULUM.md.
- **Daily goal:** 20 XP, shown on the lesson completion screen.

## 5. How the 180 lessons map to Duolingo-style units

Nothing in the curriculum changes — only the *shape* of a lesson:

- **Same 180 lessons:** A1 60 + A2 60 + B1 60, same 12 themes × 5 lessons,
  same titles, situations, goals, 8 words and 1 grammar rule per lesson
  (see CURRICULUM.md). A lesson keeps its lesson ID (e.g. `en-a1-05-01`).
- **Same content, re-split:** each existing lesson's dialogue, 8 words,
  grammar rule, speak lines and quiz questions are re-split into 12
  Duolingo-style exercises by the same template as A1-01 (Section 2):
  listen → translate → match → fill → translate back → listen → grammar
  choice → match → fill → translate → speak → build the sentence.
- **A2 / B1:** same template, harder content — A2 uses past/future and
  explaining, B1 uses polite requests, opinions and problem-solving, as
  already planned in CURRICULUM.md. No new curriculum is needed.
- **Daily Forever:** the same exercise engine generates the daily lesson
  (new dialogue → 12 exercises), so "always a lesson every day forever"
  still holds.
- **Production rule for lessons A1-02 onward:** write the 12 exercises
  from the lesson's own dialogue/words/grammar (data file, validated
  before rendering). If an exercise file fails validation, the app shows
  the recovery card, never a blank screen or a crash.

## 6. Language pairs and the translation-language choice

| Pair | Status |
|---|---|
| **English target, French base** | **Built now (A1-01).** French translations already existed; exercises are EN ↔ FR. |
| **French target, English base** | Next, same engine, languages swapped. French TTS voice is a separate choice (the user picks it later, like the English voice). |
| **Malagasy translations** | **Built now for A1-01, as a choice, not a course.** Every exercise carries `*_mg` fields (options, pairs, prompt, explanation, sentence) next to the French ones. The user picks "Translation language: French or Malagasy" at onboarding and in Profile; default French. The player shows the chosen translation — French options become Malagasy options, match pairs show Malagasy on the right, feedback/explanations show Malagasy. The English being learned never changes; only the translation shown changes. |
| English–Malagasy course / French–Malagasy course | **Not built, not planned.** Malagasy is a translation choice, never a separate track. |

Data rule: a Duolingo exercise is invalid without its Malagasy fields
(`options_mg` same length as `options`, `mg` on every match pair,
`prompt_mg`, `explanation_mg`). Later lessons add Malagasy the same way,
lesson by lesson — never invented in bulk for all 180 lessons at once.

## 7. What stays the same (locked)

- Auth always first (email/password + real Google Sign-In).
- Home, streak, XP, words known, daily quiz (free, 5 questions).
- No subscription, no paywall: every lesson (all 12 exercises) and
  the daily quiz are free. Money comes from DET exam bookings (Section 9).
- Female American English voice (TTS), slow/normal, Profile → Voice
  settings with hear-sample.
- Translation language choice (French default, Malagasy optional) at
  onboarding and in Profile; every Duolingo exercise carries both.
- Colorful Duolingo-style design (bright green primary, bright colors per section, chunky 3D buttons), fully responsive, no clipping.
- Lesson data is validated JSON; a bad lesson never crashes the app.
- DET booking payment is still mock in v0.1 (Papi test mode is v0.2).

## 9. Business model — Exam Prep one-time purchase (locked 2026-12-07 22:11 EAT, superseding the Pro subscription and the voucher-buying flow)

**1. Main lessons are FREE.** The user finishes the whole Duolingo-style
lesson course (English–French, translation French or Malagasy) for free.
There is no Pro subscription, no full-lesson paywall, and the old
freemium teaser gate stays OUT — main lessons are never locked behind
a payment.

**2. After finishing the whole lessons, the user can BUY Exam Prep
access — a one-time purchase, NOT a subscription.** Payment is in the
app via **Papi mobile money (MVola / Orange Money / Airtel Money)**.
Payment is **mock in v0.1 — no real money is taken**. The price in Ar
is set by the owner only; until the owner sets it, the app shows
"price to be set by the owner" and never invents a price. $0 upfront
for the owner — no voucher buying, no bulk purchase needed for this.

**3. ONLY if the payment succeeds does Exam Prep unlock.** Exam Prep
is a separate set of Duolingo English Test preparation lessons
(original mock DET exercises: reading, listening, speaking, writing,
vocabulary, timed practice). The unlock happens only on confirmed
payment success — never on starting a payment, never on a failed one.

**4. If payment fails or is cancelled, Exam Prep stays locked**, with
a clear message ("Payment did not go through — Exam Prep is still
locked") and a **retry button**. The user can try again any time.

**5. The real DET booking is a separate, later step.** After Exam Prep,
the user can book the real exam through the app: a **booking request +
help** — the student pays Duolingo directly at
englishtest.duolingo.com, or a voucher later if the owner supplies one.
The paid product in this build is **Exam Prep access, not the voucher
itself**. No voucher buying in this build.

### Facts (researched — do not invent others)

- Official DET price: **$70 USD for a single test, $118 for two tests
  ($59 each)**. The two-test bundle saves $22.
- Voucher codes are issued by Duolingo **only to authorised partners in
  its Global Partner Network**, who buy in bulk at wholesale and resell.
  An individual cannot buy a coupon from Duolingo directly.
- The official test site is **englishtest.duolingo.com**. The user takes
  the real exam there, never inside JustLanguage.

### Business steps (NOT code steps — the owner must do these before real sales)

1. **Set the Exam Prep price in Ar** (one-time) and put it in the app —
   only the owner sets this price.
2. **Set up real Papi** (test mode first, then live) so Exam Prep
   payments are real, and unlocks happen only on confirmed Papi SUCCESS.
3. For real DET bookings later: **apply to Duolingo's Global Partner
   Network** and, if the owner wants to resell vouchers, buy them in
   bulk at wholesale. Until then, booking is a request + help, and the
   student pays Duolingo directly.
4. Only then can a booking take real money and deliver a real voucher.
   Until then, bookings are requests, and the app says so honestly on
   the booking screen.

### What this changes in the app

- Pro subscription, Pro gate, Pro sheet and "Unlock Pro" are gone
  (already removed); the paid product is Exam Prep access only.
- The Exam section now has, in order: (1) free mock practice test,
  (2) Exam Prep — locked until a successful one-time Papi payment,
  (3) book the real test — a booking request, no payment taken in the
  app for the test itself.
- The Female American English voice, Duolingo-style lessons,
  English–French core and Malagasy translation choice are unchanged.

## 8. What is still NOT in scope

Leagues, leaderboards, gems/shop, friends, Duolingo stories, offline
download, real recorded MP3s, Supabase, real Papi, lessons A1-02 to
A1-60 / A2 / B1 as Duolingo exercises (only A1-01 is converted now —
the other 179 lessons follow the same template in production batches).

## 9. Premium-video rules, re-applied on the colorful redesign (2026-12-08)

The user asked that the rules from the two YouTube design videos
still apply on top of the colorful Duolingo look. They were
re-audited and re-applied (not just carried over from the old
white/charcoal MVP):

- **Raroque — animation Levels 1–4:** every state change shows
  feedback and motion — press-scale on all buttons, fade+slide
  between onboarding slides and lesson exercises, animated
  hearts/XP counts in the lesson top bar, a one-time pop on the
  current lesson-path node, scale-in celebration with confetti
  dots and XP count-up, one small shake on a wrong answer. No
  looping animations; every motion runs once and stops.
- **Raroque — custom illustrations:** the code-drawn Lingua
  mascot (green face, purple graduation cap), coffee cup, book
  and star stay original and colorful; the user's own black
  book-in-cloud logo is used as-is, never recolored.
- **Tim Gabe — design theater:** no dead ends, no "nothing".
  Loading states show what the system is doing
  (`JLLoadingState`); the placement test, practice test and
  Exam Prep load failures all show the same recovery card
  (what happened / what is safe / Try again + a way out);
  audio failure in a lesson shows a recovery strip with
  "Try the sound again"; auth errors use one inline error
  style; Review's "I knew it" / "I didn't know" now say what
  actually happened and both can be undone.
- **Tim Gabe — cohesion:** Daily Quiz and the practice test now
  answer exactly like a lesson exercise (pick → Check →
  feedback → Next), and the practice test uses the same big
  round speaker button as lessons. Stale "teaser / Pro"
  copy was removed (the dead `JLLimitBadge` is gone); every
  screen says "all lessons free" the same way.
- **Tim Gabe — service recovery:** the worst moments are
  designed like success screens — out of hearts, lesson
  failed to load, Exam Prep load failed, payment cancelled
  (still locked, retry any time), no English voice on the
  phone (install one, come back, plus a way back to Profile).
- **Responsiveness:** verified with no overflow at 360×640,
  390×844, 430×932, 800×1280, 844×390 landscape,
  1280×800 landscape, 1.3× text size, and keyboard open on
  auth — for Home, Lesson, Quiz, Review, Profile, Exam,
  Practice test and Voice settings.

## 10. Duolingo video study applied (2026-12-08)

Three YouTube videos studied (full report:
`~/workspace/research_notes/duolingo-how-it-works-video-20261208-0840/report.md`):
Code With Antonio's Duolingo-clone tutorial, Tim Gabe's emotional-design
essay, Codex Community's 2026 design trends. Only the clone tutorial shows
an end-to-end flow; the other two are design essays. Applied to
JustLanguage with our own original lessons, our book mascot and blue-cloud
logo — never Duolingo's lesson text, logo, mascot or branding:

- **Winding Learn path:** linear — a finished lesson is a green check
  node, the next lesson is a star, locked lessons are grey with a lock,
  a crown ends each unit (Unit 1 Food & Restaurant, Unit 2 Transport &
  Directions). Finishing a lesson unlocks the next; finished lessons
  stay replayable. "Today's Lesson" always starts the next unfinished
  lesson.
- **Lesson screen:** X close button, grey progress bar, red hearts,
  one exercise at a time, green CHECK button. Hearts start at 5, -1
  on a wrong answer, 0 hearts = pop-up with three ways out: refill
  hearts for 50 points, practise a finished lesson, or retry free.
  No Pro / unlimited-hearts paywall — lessons are free.
- **Finish screen:** celebration with hearts left and points gained,
  plus the mascot cheering.
- **Points:** shown with a lightning bolt (XP is the points currency).
- **Quests:** earn 20 / 100 / 200 XP with green progress bars, plus a
  1,000-point milestone. Leaderboard ranks by points and lists only
  the learner — no fake players, no invented scores.
- **Mascot reactions:** our book character pops in the feedback bar —
  "Great job!" on a right answer, "You can do it — keep going!" on a
  wrong one — and cheers on the finish screen. One short pop (500ms,
  once), never a looping animation, so widget tests never hang.
- **No glassmorphism:** verified — no blurred/glassy surfaces anywhere;
  readability stays first.
- **Not verified by these videos, so not claimed from them:** placement
  test, daily goals, gems, league tiers, stories, speaking /
  listen-and-type / word-order / match-pairs exercises, exact
  questions-per-lesson. Streak, placement test and daily goal already
  exist in the app and keep working; they are not presented as findings
  of this study.
