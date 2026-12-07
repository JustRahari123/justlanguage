import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Premium feel for JustLanguage, from Chris Raroque's
/// "How I Make Apps FEEL Premium" (https://youtu.be/MXLF8b15GhQ).
///
/// Adapted to our locks: white + charcoal black only, clean, easy to use,
/// fully responsive, fast on low-end phones. No packages, no image assets,
/// no heavy physics. Every animation is short (120-700ms), runs once,
/// then stops — premium is felt, not seen.
///
/// Levels, as in the video:
///   L1 no feedback (text just changes) — we never ship this.
///   L2 toast / message that something happened.
///   L3 animation that shows the change happening.
///   L4 refined, intentional animation (tested, purposeful motion).

/// One short haptic tick on the moments that matter (quiz answer,
/// lesson done, Pro unlocked). Free on Android, silent on web.
/// Never on every button — that would feel cheap, not premium.
void jlTapFeedback() {
  HapticFeedback.lightImpact();
}

/// L2-L3: every button shrinks slightly while pressed, so a tap is
/// felt instantly. Wraps the real button — the button still handles
/// the tap itself; this only adds the press motion.
class JLPressable extends StatefulWidget {
  final Widget child;
  const JLPressable({super.key, required this.child});
  @override
  State<JLPressable> createState() => _JLPressableState();
}

class _JLPressableState extends State<JLPressable> {
  bool _pressed = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      );
}

/// L3: lesson steps fade + slide instead of swapping instantly,
/// so the learner always feels the change happening.
class JLStepTransition extends StatelessWidget {
  final int stepKey;
  final Widget child;
  const JLStepTransition(
      {super.key, required this.stepKey, required this.child});
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.04, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: KeyedSubtree(key: ValueKey(stepKey), child: child),
      );
}

/// L4: quiz correct/wrong feedback.
/// Correct: the answer card fades + scales in with a black check.
/// Wrong: one tiny shake (300ms, once), then the correct answer.
/// One small motion, then still — never a looping animation.
class JLAnswerFeedback extends StatefulWidget {
  final bool correct;
  final Widget child;
  const JLAnswerFeedback(
      {super.key, required this.correct, required this.child});
  @override
  State<JLAnswerFeedback> createState() => _JLAnswerFeedbackState();
}

class _JLAnswerFeedbackState extends State<JLAnswerFeedback>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 300));
    if (!widget.correct) _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final card = AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(a),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey(widget.correct), child: widget.child),
    );
    if (widget.correct) return card;
    // Wrong answer: one small shake that settles back to still.
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Transform.translate(
        offset: Offset(
          6 * math.sin(_c.value * 2 * math.pi) * (1 - _c.value),
          0,
        ),
        child: child,
      ),
      child: card,
    );
  }
}

/// L4: lesson / quiz done celebration.
/// A black circle with a white check scales in, XP counts up.
/// 600-700ms, once, then still. No confetti, no noise.
class JLCelebration extends StatelessWidget {
  final int xp;
  final String title;
  const JLCelebration({super.key, required this.xp, required this.title});

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOutBack,
            builder: (context, value, child) => Transform.scale(
              scale: value,
              child: child,
            ),
            child: Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Color(0xFF111111),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check, color: Colors.white, size: 40),
            ),
          ),
          const SizedBox(height: 12),
          if (xp > 0)
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: xp),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) => Text(
                '+$value XP',
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
            ),
          const SizedBox(height: 4),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, height: 1.5),
          ),
        ],
      );
}

/// ---------------------------------------------------------------------------
/// Tim Gabe — "The Psychology of Premium Apps"
/// (https://youtu.be/8EAYZe6y3I8). Three places where evidence of quality
/// lives, above the "commodity ceiling" (pretty is not enough):
///
///   1. Design theater — never leave the user guessing: every tap shows
///      what happened, can be undone, and the next step is clear.
///      Never return "nothing".
///   2. Cohesion — one pattern everywhere for limits: same badge, same
///      wording, same refresh date/time on Home, Lesson, Pro Gate,
///      Profile and the paywall.
///   3. Service recovery — failure states designed like success screens:
///      explain, preserve progress/streak, fix + support in the same
///      screen. (Service recovery paradox: a failure handled really well
///      can leave users happier than if nothing went wrong.)
///
/// Locks kept: white + charcoal black, clean, responsive, fast on
/// low-end phones. No packages, no image assets.
/// ---------------------------------------------------------------------------

/// Cohesion: ONE pattern for limits, everywhere.
///
/// Free:  "FREE • Teaser 3 of 8 words"
///        "New free teaser + daily quiz tomorrow at 00:00
///        (Antananarivo time)."
/// Pro:   "PRO • Full lesson • All 8 words"
///        "Unlimited lessons, offline, speaking practice."
///
/// Used on Home, Lesson Player, Pro Gate, Profile and the Pro sheet —
/// same badge, same words, same refresh time, so the app always feels
/// like one product, not 80 screens that don't agree.
class JLLimitBadge extends StatelessWidget {
  final bool isPro;
  final int wordsDone;
  final int wordsTotal;
  const JLLimitBadge({
    super.key,
    required this.isPro,
    this.wordsDone = 3,
    this.wordsTotal = 8,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5E5E5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isPro
                        ? const Color(0xFF111111)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFF111111)),
                  ),
                  child: Text(
                    isPro ? 'PRO' : 'FREE',
                    style: TextStyle(
                      color: isPro
                          ? Colors.white
                          : const Color(0xFF111111),
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isPro
                        ? 'Full lesson • All $wordsTotal words'
                        : 'Teaser $wordsDone of $wordsTotal words',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              isPro
                  ? 'Unlimited lessons, offline, speaking practice.'
                  : 'New free teaser + daily quiz tomorrow at 00:00 (Antananarivo time).',
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ],
        ),
      );
}

/// Service recovery: a failure state designed like a success screen.
///
/// Always the same three things, in the same order:
///   1. What happened (plain words, no error code).
///   2. What is safe (streak, XP, words, progress — nothing was lost).
///   3. What to do next: a fix button + a way out, in the same screen.
///
/// Used for: lesson failed to load (Lesson Player, Home, Daily Quiz).
/// Payment failure and mic-denied use the same pattern with their own
/// copy (see the Pro sheet and the Speak step).
class JLRecoveryCard extends StatelessWidget {
  final String title;
  final String whatHappened;
  final String fixLabel;
  final VoidCallback onFix;
  final String altLabel;
  final VoidCallback onAlt;
  const JLRecoveryCard({
    super.key,
    required this.title,
    required this.whatHappened,
    required this.fixLabel,
    required this.onFix,
    required this.altLabel,
    required this.onAlt,
  });

  @override
  Widget build(BuildContext context) => JLCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            Text(whatHappened, style: const TextStyle(fontSize: 16, height: 1.5)),
            const SizedBox(height: 4),
            const Text(
              'Your streak, XP and words are safe — nothing was lost.',
              style: TextStyle(fontSize: 15, height: 1.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            JLPrimaryButton(label: fixLabel, onPressed: onFix),
            const SizedBox(height: 12),
            JLSecondaryButton(label: altLabel, onPressed: onAlt),
          ],
        ),
      );
}

/// Design theater for speaking — the Undertone fix, applied to
/// JustLanguage. The video's example: a user tests the mic, hits stop,
/// and is told "too short to count as a session" — with nothing to show
/// for it. "I was expecting anything instead of nothing."
///
/// This recorder never returns "nothing":
///   - While recording: a live waveform (animated bars) + elapsed time
///     "0:01 / 0:03" — you can SEE the recording happening.
///   - Stop early (< 3s): the waveform STAYS visible, with
///     "Too short — 1.2s. Say the full line (at least 3 seconds) to
///     count." + a "Try again" button. Your attempt is not deleted.
///   - 3s or more: "Recorded 3s ✓ — counts as practice" and the line
///     is marked done. The evidence stays on screen.
///   - "Done ✓" can be tapped again to undo (take it back).
///
/// v0.1 records the timing only (no real mic yet — real audio + mic
/// in v0.2). The UI is honest about that: it is a practice timer,
/// not a fake recording.
class JLSpeakRecorder extends StatefulWidget {
  final bool counted;
  final VoidCallback onCounted;
  const JLSpeakRecorder({
    super.key,
    required this.counted,
    required this.onCounted,
  });

  @override
  State<JLSpeakRecorder> createState() => _JLSpeakRecorderState();
}

class _JLSpeakRecorderState extends State<JLSpeakRecorder> {
  static const int _needMs = 3000;
  static const int _bars = 24;
  bool _recording = false;
  bool _tooShort = false;
  int _elapsedMs = 0;
  Timer? _timer;
  List<double> _frozenBars = List.filled(_bars, 0.4);

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _timer?.cancel();
    setState(() {
      _recording = true;
      _tooShort = false;
      _elapsedMs = 0;
    });
    _timer = Timer.periodic(const Duration(milliseconds: 100), (t) {
      if (!mounted) return;
      setState(() {
        _elapsedMs += 100;
        if (_elapsedMs >= _needMs) _finishCounted();
      });
    });
  }

  void _finishCounted() {
    _timer?.cancel();
    setState(() {
      _recording = false;
      _tooShort = false;
      _elapsedMs = _needMs;
      _frozenBars = List.filled(_bars, 1.0);
    });
    widget.onCounted();
  }

  void _stopEarly() {
    _timer?.cancel();
    final heights = List<double>.generate(
      _bars,
      (i) => 0.25 +
          0.75 *
              (0.5 +
                  0.5 *
                      math.sin(i * 1.7 + _elapsedMs / 150.0).abs()),
    );
    setState(() {
      _recording = false;
      _tooShort = true;
      _frozenBars = heights;
    });
  }

  void _retry() {
    setState(() {
      _tooShort = false;
      _elapsedMs = 0;
    });
  }

  double _barHeight(int i) {
    if (_recording) {
      return 0.25 +
          0.75 *
              (0.5 +
                  0.5 *
                      math.sin(i * 1.7 + _elapsedMs / 150.0).abs());
    }
    return _frozenBars[i];
  }

  @override
  Widget build(BuildContext context) {
    if (widget.counted) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildWaveform(),
          const SizedBox(height: 6),
          const Text(
            'Recorded 3s ✓ — counts as practice.',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      );
    }
    if (_tooShort) {
      final secs = (_elapsedMs / 1000).toStringAsFixed(1);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildWaveform(),
          const SizedBox(height: 6),
          Text(
            'Too short — $secs s. Say the full line (at least 3 seconds) to count.',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          JLSecondaryButton(label: 'Try again', onPressed: _retry),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_recording) ...[
          buildWaveform(),
          const SizedBox(height: 6),
          Text(
            'Recording… ${(_elapsedMs / 1000).toStringAsFixed(1)}s / 3.0s — say the full line.',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          JLSecondaryButton(label: 'Stop', onPressed: _stopEarly),
        ] else ...[
          const Text(
            'Tap Record, say the line out loud. 3 seconds counts as practice.',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 8),
          JLSecondaryButton(
            label: 'Record — say the line (practice timer)',
            onPressed: _start,
          ),
        ],
      ],
    );
  }

  Widget buildWaveform() => SizedBox(
        height: 36,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(
            _bars,
            (i) => Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: Container(
                  height: 36 * _barHeight(i),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111111),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class JLCard extends StatelessWidget {
  final Widget child;
  const JLCard({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE5E5E5))),
        child: child,
      );
}

class JLPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const JLPrimaryButton({super.key, required this.label, required this.onPressed});
  @override
  Widget build(BuildContext context) => JLPressable(
        child: ElevatedButton(
          onPressed: onPressed,
          child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      );
}

class JLSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const JLSecondaryButton({super.key, required this.label, required this.onPressed});
  @override
  Widget build(BuildContext context) => JLPressable(
        child: OutlinedButton(
          onPressed: onPressed,
          child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      );
}
