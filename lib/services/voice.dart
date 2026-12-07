import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Real voice for JustLanguage — the phone's own text-to-speech engine
/// (flutter_tts), NOT a recording and NOT a simulation.
///
/// The user chose: **Female, American English (en-US)**.
/// flutter_tts ships no fixed voice: it uses the voices already installed
/// on the phone (Google Text-to-Speech on Android). Voice names differ
/// per phone, so no specific voice name is ever hard-coded here. The
/// default is picked by rule — locale `en-US` + a female-sounding name
/// when one exists — with a fallback to the phone's default en-US voice.
/// The user can change it later in Profile → Voice, by listening to a
/// sample of each real installed voice.
///
/// Real recorded MP3s are still a future item; this speaks the lesson
/// text live with the device voice. French-track voices (`fr-FR`) are
/// a separate choice later, using the same settings screen.
class VoiceInfo {
  final String name;
  final String locale;
  const VoiceInfo({required this.name, required this.locale});

  /// "Female • American English", "Male • British English", or
  /// "Voice • en-AU" when the name carries no gender hint.
  String get displayName {
    final lower = name.toLowerCase();
    final gender = lower.contains('female')
        ? 'Female'
        : lower.contains('male')
            ? 'Male'
            : 'Voice';
    final accent = switch (locale.toLowerCase()) {
      'en-us' => 'American English',
      'en-gb' => 'British English',
      'en-au' => 'Australian English',
      'en-ca' => 'Canadian English',
      _ => locale,
    };
    return '$gender • $accent';
  }

  Map<String, String> get asMap => {'name': name, 'locale': locale};
}

/// Smallest surface the audio service needs from a TTS engine, so the
/// real engine can be swapped for a fake in tests (tests must never
/// need a real voice or a platform plugin).
abstract class TtsEngine {
  Future<List<Map<String, String>>> getVoices();
  Future<void> setLanguage(String language);
  Future<void> setSpeechRate(double rate);
  Future<void> setPitch(double pitch);
  Future<void> setVoice(Map<String, String> voice);
  Future<void> speak(String text);
  Future<void> stop();
  Future<void> awaitSpeakCompletion(bool value);
  void setCompletionHandler(VoidCallback callback);
}

/// The real engine (flutter_tts). Created lazily — constructing
/// [LessonAudio] at app startup must never touch platform code (same
/// crash lesson as Google Sign-In): the FlutterTts object is only
/// created the first time audio is actually used.
class RealTtsEngine implements TtsEngine {
  FlutterTts? _tts;

  FlutterTts get _engine {
    final tts = _tts ??= FlutterTts();
    tts.setCompletionHandler(() => _onComplete?.call());
    return tts;
  }

  VoidCallback? _onComplete;

  @override
  Future<List<Map<String, String>>> getVoices() async {
    final raw = await _engine.getVoices as List<dynamic>;
    return raw
        .whereType<Map<Object?, Object?>>()
        .map((v) => {
              'name': '${v['name'] ?? ''}',
              'locale': '${v['locale'] ?? ''}',
            })
        .where((v) => v['name']!.isNotEmpty && v['locale']!.isNotEmpty)
        .toList();
  }

  @override
  Future<void> setLanguage(String language) => _engine.setLanguage(language);

  @override
  Future<void> setSpeechRate(double rate) => _engine.setSpeechRate(rate);

  @override
  Future<void> setPitch(double pitch) => _engine.setPitch(pitch);

  @override
  Future<void> setVoice(Map<String, String> voice) => _engine.setVoice(voice);

  @override
  Future<void> speak(String text) => _engine.speak(text);

  @override
  Future<void> stop() => _engine.stop();

  @override
  Future<void> awaitSpeakCompletion(bool value) =>
      _engine.awaitSpeakCompletion(value);

  @override
  void setCompletionHandler(VoidCallback callback) {
    _onComplete = callback;
    _tts?.setCompletionHandler(callback);
  }
}

/// Where the user's voice choice is kept. v0.1 keeps it in memory for
/// the session (the app's progress is local-only in v0.1 too); a
/// persistent store (shared_preferences / Supabase profile) is v0.2.
abstract class VoiceStore {
  VoiceInfo? load();
  void save(VoiceInfo? voice);
}

class InMemoryVoiceStore implements VoiceStore {
  VoiceInfo? _saved;
  @override
  VoiceInfo? load() => _saved;
  @override
  void save(VoiceInfo? voice) => _saved = voice;
}

/// Real lesson audio. Replaces the old simulated `AudioPreview`
/// (2-second fake "playing" with no sound) — there is no fake audio
/// left anywhere in the app.
class LessonAudio extends ChangeNotifier {
  static const String defaultLocale = 'en-US';
  static const String sampleText =
      'Hello! Welcome to our cafe. What would you like?';
  static const double slowRate = 0.5;
  static const double normalRate = 1.0;
  static const double pitch = 1.0;

  final TtsEngine _engine;
  final VoiceStore _store;

  LessonAudio({TtsEngine? engine, VoiceStore? store})
      : _engine = engine ?? RealTtsEngine(),
        _store = store ?? InMemoryVoiceStore() {
    _engine.setCompletionHandler(_onUtteranceComplete);
  }

  /// Label of what is playing now (`'dialogue'`, a dialogue line, a
  /// word, a speak line), or null when nothing is playing.
  String? playingLabel;

  /// Slow (0.5x) by default — the lesson says "first slow, then normal".
  bool slow = true;
  double get rate => slow ? slowRate : normalRate;

  /// Set when the device cannot speak (no TTS engine / no voice):
  /// the UI shows this instead of pretending to play.
  String? audioError;

  List<VoiceInfo> englishVoices = [];
  bool voicesLoaded = false;
  VoiceInfo? selectedVoice;

  bool get isPlaying => playingLabel != null;

  void _onUtteranceComplete() {
    // Sequential playback (dialogue / word + example) clears the label
    // itself when it finishes; a completion mid-sequence must not
    // clear it early. Single plays rely on this to clear the label.
    if (!_sequential && playingLabel != null) {
      playingLabel = null;
      notifyListeners();
    }
  }

  int _dialogueToken = 0;
  bool _sequential = false;
  bool _voicesLoading = false;

  /// Loads the phone's real installed English voices (once) and picks
  /// the default: Female, American English. Never throws — on failure
  /// the audio just reports unavailable and the lesson still works.
  Future<void> loadVoices() async {
    if (voicesLoaded || _voicesLoading) return;
    _voicesLoading = true;
    try {
      final raw = await _engine.getVoices();
      final all = raw
          .map((v) => VoiceInfo(name: v['name']!, locale: v['locale']!))
          .where((v) => v.locale.toLowerCase().startsWith('en'))
          .toList();
      englishVoices = all;
      voicesLoaded = true;
      final saved = _store.load();
      if (saved != null &&
          all.any((v) => v.name == saved.name && v.locale == saved.locale)) {
        selectedVoice = saved;
      } else {
        selectedVoice = _pickDefault(all);
      }
    } catch (e) {
      audioError =
          'Voice is not available on this phone right now. Check your phone\'s Text-to-Speech settings.';
      debugPrint('JustLanguage voice load failed: $e');
    } finally {
      _voicesLoading = false;
      notifyListeners();
    }
  }

  /// Default pick, by rule — never a hard-coded voice name:
  /// en-US + female first, then any en-US, then any English voice.
  static VoiceInfo? _pickDefault(List<VoiceInfo> voices) {
    final us = voices
        .where((v) => v.locale.toLowerCase() == 'en-us')
        .toList();
    final femaleUs = us.where(
        (v) => v.name.toLowerCase().contains('female'));
    if (femaleUs.isNotEmpty) return femaleUs.first;
    if (us.isNotEmpty) return us.first;
    final femaleEn = voices.where(
        (v) => v.name.toLowerCase().contains('female'));
    if (femaleEn.isNotEmpty) return femaleEn.first;
    return voices.isEmpty ? null : voices.first;
  }

  /// Applies the chosen voice + language + speed to the engine.
  Future<void> _applyVoice() async {
    await _engine.setLanguage(defaultLocale);
    await _engine.setSpeechRate(rate);
    await _engine.setPitch(pitch);
    final voice = selectedVoice;
    if (voice != null) {
      try {
        await _engine.setVoice(voice.asMap);
      } catch (_) {
        // A voice that vanished (uninstalled) must not kill audio:
        // fall back to the phone's default en-US voice.
        selectedVoice = null;
      }
    }
  }

  /// Plays one piece of text. Tapping the same thing again stops it.
  /// Returns false when the device cannot speak (error is in
  /// [audioError]); the lesson screen shows that message.
  Future<bool> play(String label) async {
    if (playingLabel == label) {
      await stop();
      return true;
    }
    await stop();
    audioError = null;
    try {
      await loadVoices();
      await _engine.awaitSpeakCompletion(true);
      await _applyVoice();
      playingLabel = label;
      notifyListeners();
      await _engine.speak(label);
      if (playingLabel == label) {
        playingLabel = null;
        notifyListeners();
      }
      return true;
    } catch (e) {
      playingLabel = null;
      audioError =
          'Voice is not available on this phone right now. Check your phone\'s Text-to-Speech settings.';
      debugPrint('JustLanguage speak failed: $e');
      notifyListeners();
      return false;
    }
  }

  /// Speaks the full dialogue, line by line, in order, at the
  /// selected speed. Tapping again stops it.
  Future<bool> playDialogue(List<String> lines) async {
    if (playingLabel == 'dialogue') {
      await stop();
      return true;
    }
    await stop();
    audioError = null;
    final token = ++_dialogueToken;
    _sequential = true;
    try {
      await loadVoices();
      await _engine.awaitSpeakCompletion(true);
      await _applyVoice();
      playingLabel = 'dialogue';
      notifyListeners();
      for (final line in lines) {
        if (token != _dialogueToken) return false; // stopped / replaced
        await _engine.speak(line);
      }
      if (token == _dialogueToken) {
        playingLabel = null;
        notifyListeners();
      }
      return true;
    } catch (e) {
      if (token == _dialogueToken) {
        playingLabel = null;
        audioError =
            'Voice is not available on this phone right now. Check your phone\'s Text-to-Speech settings.';
        notifyListeners();
      }
      debugPrint('JustLanguage dialogue failed: $e');
      return false;
    } finally {
      if (token == _dialogueToken) _sequential = false;
    }
  }

  /// Speaks the word, then its example sentence.
  Future<bool> playWord(String word, String example) async {
    if (playingLabel == word) {
      await stop();
      return true;
    }
    await stop();
    audioError = null;
    final token = ++_dialogueToken;
    _sequential = true;
    try {
      await loadVoices();
      await _engine.awaitSpeakCompletion(true);
      await _applyVoice();
      playingLabel = word;
      notifyListeners();
      await _engine.speak(word);
      if (token != _dialogueToken) return false;
      await _engine.speak(example);
      if (token == _dialogueToken) {
        playingLabel = null;
        notifyListeners();
      }
      return true;
    } catch (e) {
      if (token == _dialogueToken) {
        playingLabel = null;
        audioError =
            'Voice is not available on this phone right now. Check your phone\'s Text-to-Speech settings.';
        notifyListeners();
      }
      debugPrint('JustLanguage word audio failed: $e');
      return false;
    } finally {
      if (token == _dialogueToken) _sequential = false;
    }
  }

  /// The user picks a voice in Profile → Voice by hearing it first.
  Future<void> previewVoice(VoiceInfo voice) async {
    await stop();
    final previous = selectedVoice;
    selectedVoice = voice;
    try {
      await loadVoices();
      await _engine.awaitSpeakCompletion(true);
      await _applyVoice();
      playingLabel = 'sample:${voice.name}';
      notifyListeners();
      await _engine.speak(sampleText);
      playingLabel = null;
      notifyListeners();
    } catch (e) {
      playingLabel = null;
      audioError =
          'That voice could not be played on this phone. Try another voice.';
      notifyListeners();
    } finally {
      // Previewing must not change the saved choice.
      selectedVoice = previous;
    }
  }

  /// Saves the user's voice choice and applies it from now on.
  Future<void> selectVoice(VoiceInfo voice) async {
    selectedVoice = voice;
    _store.save(voice);
    await stop();
    notifyListeners();
  }

  /// Back to the default: Female, American English (by rule, per phone).
  Future<void> useDefaultVoice() async {
    selectedVoice = _pickDefault(englishVoices);
    _store.save(null);
    await stop();
    notifyListeners();
  }

  void toggleSpeed() {
    slow = !slow;
    notifyListeners();
  }

  Future<void> stop() async {
    _dialogueToken++;
    if (playingLabel != null) {
      playingLabel = null;
      notifyListeners();
    }
    try {
      await _engine.stop();
    } catch (_) {
      // Stopping must never crash the app.
    }
  }

  @override
  void dispose() {
    unawaited(stop());
    super.dispose();
  }
}
