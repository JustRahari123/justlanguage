import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'logo_data.dart';

/// Premium feel for JustLanguage, from Chris Raroque's
/// "How I Make Apps FEEL Premium" (https://youtu.be/MXLF8b15GhQ).
///
/// Adapted to our locks: colorful Duolingo-style look, clean, easy to use,
/// fully responsive, fast on low-end phones. No packages, no image assets,
/// no heavy physics. Every animation is short (120-700ms), runs once,
/// then stops — premium is felt, not seen.
///
/// Levels, as in the video:
///   L1 no feedback (text just changes) — we never ship this.
///   L2 toast / message that something happened.
///   L3 animation that shows the change happening.
///   L4 refined, intentional animation (tested, purposeful motion).

/// JustLanguage color system — premium violet (see JLColors).
/// Premium identity (Figma premium redesign, 2026-12-08):
/// white #FFFFFF + charcoal #171321 base, royal violet #6D28D9
/// primary (gradient #7C3AED -> #4F46E5), coral #FF6B5B hearts,
/// amber #F5A623 XP, mint #00BFA6 correct, lavender-grey #F6F5FB
/// surfaces, #E9E7F2 borders, 20px card radii, pill buttons.
/// The old Duolingo-green / blue / red / gold names are kept as
/// aliases mapped to the new tokens, so existing call sites keep
/// working while every pixel is now violet.
class JLColors {
  const JLColors._();
  // New tokens.
  static const Color violet = Color(0xFF6D28D9);
  static const Color violetLight = Color(0xFF7C3AED);
  static const Color indigo = Color(0xFF4F46E5);
  static const Color indigoDeep = Color(0xFF3730A3);
  static const Color coral = Color(0xFFFF6B5B);
  static const Color coralDark = Color(0xFFE05244);
  static const Color coralLight = Color(0xFFFFE9E6);
  static const Color amber = Color(0xFFF5A623);
  static const Color amberDark = Color(0xFFB7791F);
  static const Color amberLight = Color(0xFFFFF3D6);
  static const Color mint = Color(0xFF00BFA6);
  static const Color mintDark = Color(0xFF00897B);
  static const Color mintLight = Color(0xFFD9F5F0);
  static const Color surface = Color(0xFFF6F5FB);
  static const Color violetTint = Color(0xFFF3EFFC);
  static const Color lavenderFill = Color(0xFFEFEAFB);
  static const LinearGradient violetGradient =
      LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFF4F46E5)]);
  // Legacy names, mapped per the spec §2 palette mapping.
  static const Color green = violet;
  static const Color greenDark = indigo;
  static const Color greenLight = violetTint;
  static const Color greenTint = violetTint;
  static const Color blue = violet;
  static const Color blueDark = indigo;
  static const Color blueLight = violetTint;
  static const Color purple = violet;
  static const Color purpleDark = indigo;
  static const Color purpleLight = violetTint;
  static const Color orange = amber;
  static const Color orangeDark = amberDark;
  static const Color orangeLight = amberLight;
  static const Color pink = violet;
  static const Color pinkDark = indigo;
  static const Color pinkLight = violetTint;
  static const Color red = coral;
  static const Color redDark = coralDark;
  static const Color redLight = coralLight;
  static const Color gold = amber;
  static const Color goldDark = amberDark;
  static const Color goldLight = amberLight;
  static const Color ink = Color(0xFF171321);
  static const Color muted = Color(0xFF6B6580);
  static const Color line = Color(0xFFE9E7F2);
}

/// The JustLanguage logo — the user's own logo (smiling open-book
/// character inside a blue cloud outline, on white), supplied
/// 2026-12-08. Shown as-is, never recolored.
/// The bytes live in logo_data.dart (base64 text) because the repo push
/// only accepts text files — see that file.
class JLLogo extends StatelessWidget {
  final double size;
  const JLLogo({super.key, this.size = 64});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.22),
        child: Image.memory(
          base64Decode(jlLogoBase64),
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );
}

/// The learner's profile photo (base64 text from the image picker),
/// or their initials on a violet circle when no photo was chosen.
/// Used on Home and Profile. A bad photo string never breaks the
/// screen — it falls back to initials.
class JLProfileAvatar extends StatelessWidget {
  final String? photoBase64;
  final String name;
  final double size;
  const JLProfileAvatar({super.key, required this.photoBase64, required this.name, this.size = 56});

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final photo = photoBase64;
    if (photo != null && photo.isNotEmpty) {
      try {
        return ClipOval(
          child: Image.memory(
            base64Decode(photo),
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => _fallback(),
          ),
        );
      } catch (_) {
        return _fallback();
      }
    }
    return _fallback();
  }

  Widget _fallback() => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(color: JLColors.violet, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: Text(_initials, style: TextStyle(color: Colors.white, fontSize: size * 0.36, fontWeight: FontWeight.w900)),
      );
}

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
/// A green circle with a white check scales in, colorful confetti
/// dots pop around it, XP counts up in gold.
/// 600-700ms, once, then still.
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
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                const Positioned(left: -34, top: -6, child: _ConfettiDot(JLColors.violet)),
                const Positioned(right: -36, top: 2, child: _ConfettiDot(JLColors.amber)),
                const Positioned(left: -28, bottom: -8, child: _ConfettiDot(JLColors.coral)),
                const Positioned(right: -30, bottom: -4, child: _ConfettiDot(JLColors.mint)),
                const Positioned(left: -8, top: -26, child: _ConfettiDot(JLColors.violetLight)),
                const Positioned(right: -6, top: -24, child: _ConfettiDot(JLColors.amber)),
                Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    color: JLColors.mint,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Color(0x14000000), offset: Offset(0, 4), blurRadius: 12),
                    ],
                  ),
                  child: const Icon(Icons.check, color: Colors.white, size: 40),
                ),
              ],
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
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: JLColors.amber),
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

/// One confetti dot for the celebration.
class _ConfettiDot extends StatelessWidget {
  final Color color;
  const _ConfettiDot(this.color);
  @override
  Widget build(BuildContext context) => Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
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
///   2. Cohesion — one pattern everywhere: same colors, same
///      buttons, same cards, same feedback style on Home, Lesson,
///      Quiz, Review, Profile and Exam. Limits are shown the same
///      way everywhere too: hearts + XP in the lesson top bar,
///      streak / XP / words pills on Home and Profile, and the Exam
///      Prep lock always says the same thing ("still locked — try
///      again any time") wherever it appears.
///   3. Service recovery — failure states designed like success screens:
///      explain, preserve progress/streak, fix + support in the same
///      screen. (Service recovery paradox: a failure handled really well
///      can leave users happier than if nothing went wrong.)
///
/// Locks kept: colorful Duolingo-style look, clean, responsive, fast on
/// low-end phones. No packages, no image assets.
/// ---------------------------------------------------------------------------

/// Loading state that shows what the system is doing (Tim Gabe:
/// "showing what the system is doing" is one of the unglamorous
/// parts AI skips). Never a bare spinner and never a bare
/// "Loading…" line: a spinner + plain words + what is safe.
class JLLoadingState extends StatelessWidget {
  final String message;
  const JLLoadingState({super.key, required this.message});
  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 32),
          const CircularProgressIndicator(color: JLColors.violet),
          const SizedBox(height: 16),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, height: 1.5)),
          const SizedBox(height: 4),
          const Text('Your streak, XP and words are safe.',
              textAlign: TextAlign.center,
              style: TextStyle(color: JLColors.muted, fontSize: 14)),
        ],
      );
}

/// Inline error strip: the same red-tint card everywhere an error
/// appears inline (auth, audio), so an error always looks like the
/// same product. Message + what is safe, never a bare red line.
class JLInlineError extends StatelessWidget {
  final String message;
  const JLInlineError({super.key, required this.message});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: JLColors.redLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: JLColors.red, width: 2),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('!',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: JLColors.redDark)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message,
                  style: const TextStyle(
                      fontSize: 15, height: 1.4, color: JLColors.redDark)),
            ),
          ],
        ),
      );
}

/// A count that animates when it changes (Raroque L3: the change is
/// felt, not just swapped). Used for hearts and XP in the lesson
/// top bar: +2 XP pops in instead of the number silently changing.
class JLCountLabel extends StatelessWidget {
  final String value;
  final Color color;
  const JLCountLabel({super.key, required this.value, required this.color});
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: Tween<double>(begin: 0.7, end: 1.0).animate(animation),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: Text(
          value,
          key: ValueKey(value),
          style: TextStyle(
              fontWeight: FontWeight.w900, fontSize: 16, color: color),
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
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: JLColors.amber,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Color(0x14000000), offset: Offset(0, 3), blurRadius: 8),
                ],
              ),
              child: const Center(
                child: Text('!',
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Colors.white)),
              ),
            ),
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
            style: TextStyle(fontWeight: FontWeight.w800, color: JLColors.mintDark),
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
            style: const TextStyle(fontWeight: FontWeight.w800, color: JLColors.red),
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
                    color: JLColors.violet,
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
  /// Soft background tint (default white) and border color, so a card
  /// can carry its section color — blue for practice, orange for Exam
  /// Prep, green for a correct answer, red for a wrong one.
  final Color? tint;
  final Color? borderColor;
  const JLCard({super.key, required this.child, this.tint, this.borderColor});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: tint ?? JLColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor ?? JLColors.line, width: 1),
            boxShadow: const [
              BoxShadow(color: Color(0x0F171321), offset: Offset(0, 8), blurRadius: 24),
            ]),
        child: child,
      );
}

/// Primary action — chunky Duolingo-style button: bright fill, rounded
/// corners, and a darker bottom edge (the 3D feel) drawn as a shadow
/// under the button. [color]/[shadowColor] pick the section color
/// (green by default, blue for Exam, orange for Quiz). When
/// [keepColorWhenDisabled] is true (a matched pair), the button stays
/// its color even though it cannot be tapped.
class JLPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final Color shadowColor;
  final bool keepColorWhenDisabled;
  const JLPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = JLColors.violet,
    this.shadowColor = JLColors.indigo,
    this.keepColorWhenDisabled = false,
  });
  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null && !keepColorWhenDisabled;
    return JLPressable(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: disabled
              ? null
              : LinearGradient(colors: [color, shadowColor]),
          color: disabled ? const Color(0xFFE9E7F2) : null,
          boxShadow: [
            BoxShadow(
              color: disabled
                  ? Colors.transparent
                  : color.withOpacity(0.35),
              offset: const Offset(0, 8),
              blurRadius: 16,
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            disabledBackgroundColor: Colors.transparent,
            disabledForegroundColor: const Color(0xFFAFAFAF),
            minimumSize: const Size.fromHeight(56),
            elevation: 0,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28)),
          ),
          child: Text(label,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        ),
      ),
    );
  }
}

/// Secondary action — white button with a light-grey border and the
/// same darker bottom edge, so it matches the primary button's shape.
class JLSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const JLSecondaryButton(
      {super.key, required this.label, required this.onPressed});
  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    return JLPressable(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: disabled
                  ? const Color(0xFFD7D7D7)
                  : JLColors.line,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: JLColors.ink,
            disabledForegroundColor: const Color(0xFFAFAFAF),
            minimumSize: const Size.fromHeight(52),
            side: const BorderSide(color: JLColors.line, width: 2),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
          ),
          child: Text(label,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}

/// Big round speaker button, Duolingo-style: a blue circle with a
/// white speaker icon. Tap to hear the sentence (Female American
/// English TTS); tap again to stop. Used by listen / translate /
/// speak exercises. [playing] switches the icon to Stop.
class JLSpeakerButton extends StatelessWidget {
  final bool playing;
  final VoidCallback onPressed;
  final double size;
  const JLSpeakerButton(
      {super.key, required this.playing, required this.onPressed, this.size = 72});
  @override
  Widget build(BuildContext context) => JLPressable(
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
                colors: [JLColors.violetLight, JLColors.indigo]),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: Color(0x40171321), offset: Offset(0, 4), blurRadius: 12),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPressed,
              child: Icon(
                playing ? Icons.stop : Icons.volume_up,
                color: Colors.white,
                size: size * 0.5,
              ),
            ),
          ),
        ),
      );
}

/// Answer choice state, Duolingo-style.
enum JLOptionState { normal, selected, correct, wrong }

/// One big answer choice — a full-width rounded card, Duolingo-style.
/// Default: white with a light-grey border. Selected: light-blue fill
/// with a blue border. After answering: green for the correct answer,
/// red for a wrong pick.
class JLOptionButton extends StatelessWidget {
  final String label;
  final JLOptionState state;
  final VoidCallback? onPressed;
  const JLOptionButton(
      {super.key,
      required this.label,
      this.state = JLOptionState.normal,
      required this.onPressed});

  Color get _bg => switch (state) {
        JLOptionState.normal => JLColors.surface,
        JLOptionState.selected => JLColors.violetTint,
        JLOptionState.correct => JLColors.mint,
        JLOptionState.wrong => JLColors.coral,
      };
  Color get _border => switch (state) {
        JLOptionState.normal => JLColors.line,
        JLOptionState.selected => JLColors.violet,
        JLOptionState.correct => JLColors.mint,
        JLOptionState.wrong => JLColors.coral,
      };
  Color get _text => switch (state) {
        JLOptionState.normal => JLColors.ink,
        JLOptionState.selected => JLColors.violet,
        JLOptionState.correct => Colors.white,
        JLOptionState.wrong => Colors.white,
      };

  @override
  Widget build(BuildContext context) => JLPressable(
        child: Container(
          decoration: BoxDecoration(
            color: _bg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _border, width: 2),
            boxShadow: [
              BoxShadow(color: _border.withOpacity(0.25), offset: const Offset(0, 4), blurRadius: 8),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onPressed,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: SizedBox(
                  width: double.infinity,
                  child: Text(label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: _text)),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Big button for use on a colored bar: white fill, colored bold text,
/// darker bottom edge. Used by the lesson feedback bar (green/red).
class JLBarButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onPressed;
  const JLBarButton(
      {super.key,
      required this.label,
      required this.color,
      required this.onPressed});
  @override
  Widget build(BuildContext context) => JLPressable(
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [BoxShadow(color: color, offset: const Offset(0, 4))],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: onPressed,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: color)),
              ),
            ),
          ),
        ),
      );
}
