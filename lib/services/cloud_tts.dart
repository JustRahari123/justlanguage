import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Google Cloud Text-to-Speech for JustLanguage — live cloud voice.
///
/// The user chose Google Cloud TTS (free tier) over ElevenLabs
/// (2026-12-08): natural neural voice, no MP3s to pre-generate for
/// all 180 lessons. The app calls the API live for each lesson line
/// and caches the audio per sentence, so the same line is never
/// re-paid / re-fetched in the same session.
///
/// Voice: **en-US-Neural2-F** — female, American English, the
/// closest free-tier match to the Duolingo-style lesson voice.
/// Normal rate 1.0x, slow rate 0.75x (a neural voice at 0.5x sounds
/// stretched; 0.75x is slow and still natural).
///
/// SECURITY — the API key is NEVER in this file, in the repo, in
/// chat, or in memory notes. It is supplied at build time with
/// `--dart-define=GOOGLE_TTS_API_KEY=...` (CI: a GitHub Actions
/// secret of the same name) and read here with
/// `String.fromEnvironment`. With no key, [cloudEnabled] is false
/// and the app uses only the phone's own voice (flutter_tts) —
///
/// the app must never crash or go silent just because the cloud
/// voice is not configured. Any cloud failure (no internet, bad
/// key, quota) also falls back to the device voice, never to silence.
///
/// The API key itself is created in the Google Cloud console
/// (project "justlanguage") and restricted to the Cloud
/// Text-to-Speech API only. That console step is done by the parent
/// agent in the browser; this file only consumes the key.
class GoogleCloudTts {
  /// Voice used for every lesson line.
  static const String voiceName = 'en-US-Neural2-F';
  static const String languageCode = 'en-US';
  static const double slowRate = 0.75;
  static const double normalRate = 1.0;

  /// Build-time key. Empty in tests, in local builds without the
  /// flag, and in any build where the key was not supplied — that
  /// is the safe default, not an error.
  static const String apiKey =
      String.fromEnvironment('GOOGLE_TTS_API_KEY', defaultValue: '');

  static bool get cloudEnabled => apiKey.isNotEmpty;

  static const _endpoint =
      'https://texttospeech.googleapis.com/v1/text:synthesize';
}

/// Smallest surface the lesson audio needs from a cloud TTS client,
/// so tests can use a fake and never touch the network.
abstract class CloudTtsClient {
  /// Synthesizes [text] at [rate] and returns MP3 bytes, or null
  /// when the cloud voice is unavailable. Implementations may throw;
  /// callers must treat any failure as "fall back to device voice".
  Future<Uint8List?> synthesize(String text, double rate);
}

/// Real Google Cloud TTS client. One HTTP POST per uncached sentence.
class RealCloudTtsClient implements CloudTtsClient {
  RealCloudTtsClient({http.Client? httpClient, String? apiKey})
      : _http = httpClient ?? http.Client(),
        _apiKey = apiKey ?? GoogleCloudTts.apiKey;

  final http.Client _http;
  final String _apiKey;

  /// In-session cache: key is "$rate|$text". The same lesson line
  /// is synthesized once per session, never re-paid per replay.
  final Map<String, Uint8List> _cache = {};

  @override
  Future<Uint8List?> synthesize(String text, double rate) async {
    if (_apiKey.isEmpty || text.trim().isEmpty) return null;
    final cacheKey = '$rate|$text';
    final cached = _cache[cacheKey];
    if (cached != null) return cached;
    final response = await _http.post(
      Uri.parse('${GoogleCloudTts._endpoint}?key=$_apiKey'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'input': {'text': text},
        'voice': {
          'languageCode': GoogleCloudTts.languageCode,
          'name': GoogleCloudTts.voiceName,
          'ssmlGender': 'FEMALE',
        },
        'audioConfig': {
          'audioEncoding': 'MP3',
          'speakingRate': rate,
        },
      }),
    );
    if (response.statusCode != 200) {
      debugPrint(
          'JustLanguage cloud TTS failed: HTTP ${response.statusCode}');
      return null;
    }
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final audioContent = decoded['audioContent'] as String?;
    if (audioContent == null || audioContent.isEmpty) return null;
    final bytes = base64Decode(audioContent);
    _cache[cacheKey] = bytes;
    return bytes;
  }
}

/// Smallest surface the lesson audio needs from a cloud audio player,
/// so tests can use a fake and never touch a platform plugin.
abstract class CloudAudioPlayer {
  /// Plays MP3 [bytes] and completes when playback finishes.
  Future<void> playBytes(Uint8List bytes);
  Future<void> stop();
  void setCompletionHandler(VoidCallback callback);
}

/// Real player (audioplayers, in-memory bytes — no temp files).
/// Created lazily: constructing it touches no platform code.
class RealCloudAudioPlayer implements CloudAudioPlayer {
  AudioPlayer? _player;
  VoidCallback? _onComplete;
  Completer<void>? _playCompleter;
  StreamSubscription<void>? _completeSub;

  AudioPlayer get _engine {
    final player = _player ??= AudioPlayer();
    _completeSub ??= player.onPlayerComplete.listen((_) {
      _onComplete?.call();
      _playCompleter?.complete();
      _playCompleter = null;
    });
    return player;
  }

  @override
  Future<void> playBytes(Uint8List bytes) async {
    final completer = Completer<void>();
    _playCompleter = completer;
    await _engine.play(BytesSource(bytes));
    await completer.future;
  }

  @override
  Future<void> stop() async {
    _playCompleter?.complete();
    _playCompleter = null;
    try {
      await _player?.stop();
    } catch (_) {
      // Stopping must never crash the app.
    }
  }

  @override
  void setCompletionHandler(VoidCallback callback) {
    _onComplete = callback;
    // The stream listener above forwards completion to this handler.
  }
}
