import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:justlanguage/models/lesson.dart';

void main() {
  test('A1-01 lesson JSON validates and enforces the Free/Pro split', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final raw = await rootBundle.loadString('lib/data/lesson_a1_01.json');
    final lesson = Lesson.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    expect(lesson.validate(), isNull);
    expect(lesson.words.length, 8);
    expect(lesson.freeWords.length, 3);
    expect(lesson.proWords.length, 5);
    expect(lesson.quiz.length, 5);
    expect(lesson.dailyQuiz.length, 5);
    expect(lesson.dialogue.length, 9);
  });
}
