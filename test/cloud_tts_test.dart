import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:justlanguage/services/cloud_tts.dart';
import 'package:justlanguage/services/voice.dart';
import 'voice_test.dart' show FakeTtsEngine;

/// Fake cloud client: returns canned MP3 bytes, counts calls so the
/// cache can be checked. Never touches the network.
class FakeCloudTts implements CloudTtsClient {
  int calls = 0;
  bool failNext = false;
  final Map<String, int> callsPerText = {};
  @override
  Future<Uint8List?> synthesize(String text, double rate) async {
    calls++;
    callsPerText[text] = (callsPerText[text] ?? 0) + 1;
    if (failNext) throw Exception('cloud down');
    return Uint8List.fromList([1, 2, 3]);
  }
}

/// Fake cloud player: records played bytes, finishes instantly.
class FakeCloudPlayer implements CloudAudioPlayer {
  List<Uint8List> played = [];
  bool stopped = false;
  VoidCallback? _onComplete;
  @override
  Future<void> playBytes(Uint8List bytes) async {
    played.add(bytes);
    _onComplete?.call();
  }

  @override
  Future<void> stop() async => stopped = true;

  @override
  void setCompletionHandler(VoidCallback callback) => _onComplete = callback;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Cloud TTS is disabled with no API key', () {
    expect(GoogleCloudTts.apiKey, isEmpty);
    expect(GoogleCloudTts.cloudEnabled, isFalse);
  });

  test('Cloud voice name is en-US-Neural2-F, female American English', () {
    expect(GoogleCloudTts.voiceName, 'en-US-Neural2-F');
    expect(GoogleCloudTts.languageCode, 'en-US');
    expect(GoogleCloudTts.slowRate, 0.75);
    expect(GoogleCloudTts.normalRate, 1.0);
  });

  test('Real client posts the right voice and caches per sentence',
      () async {
    var posts = 0;
    Map<String, dynamic>? lastBody;
    final mock = MockClient((http.Request request) async {
      posts++;
      lastBody = jsonDecode(request.body) as Map<String, dynamic>;
      final audio = base64Encode(Uint8List.fromList([9, 9, 9]));
      return http.Response(jsonEncode({'audioContent': audio}), 200);
    });
    final client = RealCloudTtsClient(httpClient: mock, apiKey: 'test-key');
    final first = await client.synthesize('Hello!', 1.0);
    final second = await client.synthesize('Hello!', 1.0);
    final other = await client.synthesize('Goodbye!', 1.0);
    expect(first, isNotNull);
    expect(second, first);
    expect(other, isNotNull);
    // Same sentence twice = one HTTP call (cache); new sentence = 1 more.
    expect(posts, 2);
    expect(lastBody!['voice']['name'], 'en-US-Neural2-F');
    expect(lastBody!['voice']['ssmlGender'], 'FEMALE');
    expect(lastBody!['input']['text'], 'Goodbye!');
  });

  test('Real client returns null on HTTP error (caller falls back)',
      () async {
    final mock = MockClient((_) async => http.Response('denied', 403));
    final client = RealCloudTtsClient(httpClient: mock, apiKey: 'bad-key');
    expect(await client.synthesize('Hello!', 1.0), isNull);
  });

  test('Real client returns null with no key (never calls the API)',
      () async {
    var posts = 0;
    final mock = MockClient((_) async {
      posts++;
      return http.Response('{}', 200);
    });
    final client = RealCloudTtsClient(httpClient: mock, apiKey: '');
    expect(await client.synthesize('Hello!', 1.0), isNull);
    expect(posts, 0);
  });

  test('LessonAudio uses the cloud voice first when a key is set',
      () async {
    final engine = FakeTtsEngine();
    final cloud = FakeCloudTts();
    final player = FakeCloudPlayer();
    final audio = LessonAudio(
      engine: engine,
      cloudTts: cloud,
      cloudPlayer: player,
      cloudApiKey: 'test-key',
    );
    expect(audio.cloudEnabled, isTrue);
    final ok = await audio.play('Hello!');
    expect(ok, isTrue);
    expect(cloud.calls, 1);
    expect(player.played.length, 1);
    // Device engine was never asked to speak.
    expect(engine.spoken, isEmpty);
    expect(audio.voiceSource, 'cloud');
    expect(audio.isPlaying, isFalse);
  });

  test('LessonAudio falls back to the device voice when cloud fails',
      () async {
    final engine = FakeTtsEngine();
    final cloud = FakeCloudTts()..failNext = true;
    final player = FakeCloudPlayer();
    final audio = LessonAudio(
      engine: engine,
      cloudTts: cloud,
      cloudPlayer: player,
      cloudApiKey: 'test-key',
    );
    final ok = await audio.play('Hello!');
    expect(ok, isTrue);
    expect(engine.spoken, ['Hello!']);
    expect(player.played, isEmpty);
    expect(audio.voiceSource, 'device');
  });

  test('LessonAudio without a key uses only the device voice', () async {
    final engine = FakeTtsEngine();
    final cloud = FakeCloudTts();
    final player = FakeCloudPlayer();
    final audio = LessonAudio(
      engine: engine,
      cloudTts: cloud,
      cloudPlayer: player,
      cloudApiKey: '',
    );
    expect(audio.cloudEnabled, isFalse);
    await audio.play('Hello!');
    expect(cloud.calls, 0);
    expect(player.played, isEmpty);
    expect(engine.spoken, ['Hello!']);
  });

  test('Cloud dialogue plays each line through the cloud player',
      () async {
    final engine = FakeTtsEngine();
    final cloud = FakeCloudTts();
    final player = FakeCloudPlayer();
    final audio = LessonAudio(
      engine: engine,
      cloudTts: cloud,
      cloudPlayer: player,
      cloudApiKey: 'test-key',
    );
    await audio.playDialogue(['Hello!', 'How are you?']);
    expect(cloud.calls, 2);
    expect(player.played.length, 2);
    expect(engine.spoken, isEmpty);
  });
}
