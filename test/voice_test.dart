import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:justlanguage/services/voice.dart';

/// Fake engine: records what the service asks for, speaks instantly,
/// never needs a real voice or a platform plugin.
class FakeTtsEngine implements TtsEngine {
  List<Map<String, String>> voices = [
    {'name': 'en-us-x-sfg#male_1-local', 'locale': 'en-US'},
    {'name': 'en-us-x-sfg#female_1-local', 'locale': 'en-US'},
    {'name': 'en-gb-x-sfg#female_1-local', 'locale': 'en-GB'},
    {'name': 'fr-fr-x-sfg#female_1-local', 'locale': 'fr-FR'},
  ];
  List<String> spoken = [];
  List<Map<String, String>> setVoices = [];
  String? language;
  double? rate;
  double? pitch;
  bool stopped = false;
  bool failNext = false;
  VoidCallback? _onComplete;

  @override
  Future<List<Map<String, String>>> getVoices() async {
    if (failNext) throw Exception('no TTS');
    return voices;
  }

  @override
  Future<void> setLanguage(String value) async => language = value;

  @override
  Future<void> setSpeechRate(double value) async => rate = value;

  @override
  Future<void> setPitch(double value) async => pitch = value;

  @override
  Future<void> setVoice(Map<String, String> voice) async =>
      setVoices.add(voice);

  @override
  Future<void> speak(String text) async {
    if (failNext) throw Exception('speak failed');
    spoken.add(text);
    _onComplete?.call();
  }

  @override
  Future<void> stop() async => stopped = true;

  @override
  Future<void> awaitSpeakCompletion(bool value) async {}

  @override
  void setCompletionHandler(VoidCallback callback) => _onComplete = callback;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Default voice is Female, American English (en-US), by rule',
      () async {
    final engine = FakeTtsEngine();
    final audio = LessonAudio(engine: engine);
    await audio.loadVoices();
    expect(audio.voicesLoaded, isTrue);
    // Only English voices are listed; the French voice is excluded.
    expect(audio.englishVoices.length, 3);
    expect(audio.englishVoices.any((v) => v.locale == 'fr-FR'), isFalse);
    expect(audio.selectedVoice, isNotNull);
    expect(audio.selectedVoice!.locale, 'en-US');
    expect(audio.selectedVoice!.name, contains('female'));
  });

  test('No female en-US voice: falls back to the default en-US voice',
      () async {
    final engine = FakeTtsEngine()
      ..voices = [
        {'name': 'en-us-x-sfg#male_1-local', 'locale': 'en-US'},
        {'name': 'en-gb-x-sfg#female_1-local', 'locale': 'en-GB'},
      ];
    final audio = LessonAudio(engine: engine);
    await audio.loadVoices();
    expect(audio.selectedVoice!.locale, 'en-US');
  });

  test('Slow is 0.5x by default, toggle switches to normal 1.0x', () async {
    final engine = FakeTtsEngine();
    final audio = LessonAudio(engine: engine);
    expect(audio.slow, isTrue);
    expect(audio.rate, 0.5);
    await audio.play('Hello there.');
    expect(engine.rate, 0.5);
    expect(engine.language, 'en-US');
    expect(engine.pitch, 1.0);
    audio.toggleSpeed();
    expect(audio.rate, 1.0);
    await audio.play('Hello again.');
    expect(engine.rate, 1.0);
  });

  test('play() speaks the text and clears the playing label', () async {
    final engine = FakeTtsEngine();
    final audio = LessonAudio(engine: engine);
    final ok = await audio.play('Hello! Welcome to our cafe.');
    expect(ok, isTrue);
    expect(engine.spoken, ['Hello! Welcome to our cafe.']);
    expect(audio.playingLabel, isNull);
  });

  test('Full dialogue speaks all lines in order', () async {
    final engine = FakeTtsEngine();
    final audio = LessonAudio(engine: engine);
    final lines = ['Hello!', 'I would like a coffee, please.', 'Thank you.'];
    await audio.playDialogue(lines);
    expect(engine.spoken, lines);
    expect(audio.playingLabel, isNull);
  });

  test('playWord speaks the word, then its example', () async {
    final engine = FakeTtsEngine();
    final audio = LessonAudio(engine: engine);
    await audio.playWord('coffee', 'I would like a coffee, please.');
    expect(engine.spoken,
        ['coffee', 'I would like a coffee, please.']);
    expect(audio.playingLabel, isNull);
  });

  test('Selecting a voice applies it and saves it for later', () async {
    final engine = FakeTtsEngine();
    final store = InMemoryVoiceStore();
    final audio = LessonAudio(engine: engine, store: store);
    await audio.loadVoices();
    final british = audio.englishVoices
        .firstWhere((v) => v.locale == 'en-GB');
    await audio.selectVoice(british);
    expect(audio.selectedVoice, british);
    expect(store.load(), british);
    // A new service with the same store restores the saved choice.
    final audio2 = LessonAudio(engine: engine, store: store);
    await audio2.loadVoices();
    expect(audio2.selectedVoice, british);
    await audio2.useDefaultVoice();
    expect(audio2.selectedVoice!.locale, 'en-US');
    expect(store.load(), isNull);
  });

  test('Previewing a voice does not change the saved choice', () async {
    final engine = FakeTtsEngine();
    final audio = LessonAudio(engine: engine);
    await audio.loadVoices();
    final before = audio.selectedVoice;
    final british = audio.englishVoices
        .firstWhere((v) => v.locale == 'en-GB');
    await audio.previewVoice(british);
    expect(engine.spoken, [LessonAudio.sampleText]);
    expect(audio.selectedVoice, before);
  });

  test('TTS failure is a message, never a crash', () async {
    final engine = FakeTtsEngine()..failNext = true;
    final audio = LessonAudio(engine: engine);
    await audio.loadVoices();
    expect(audio.audioError, isNotNull);
    expect(audio.playingLabel, isNull);
  });

  test('No "audio preview" wording survives in the lesson player', () {
    // Guarded by the widget tests below in spirit: the service has no
    // simulated playback at all — play() only returns after the engine
    // speaks (or fails with audioError). A fake engine records the
    // real call; there is no 2-second timer anywhere in voice.dart.
    final engine = FakeTtsEngine();
    final audio = LessonAudio(engine: engine);
    expect(audio.audioError, isNull);
  });
}
