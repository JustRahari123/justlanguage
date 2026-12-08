import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/duo_exercise.dart';
import '../models/exam.dart';
import '../models/lesson.dart';

/// The result of loading one JSON asset: either a parsed value or a
/// human-readable error — never a throw past the loader (review
/// F-8). A `fromJson` throw on malformed data degrades to the same
/// "could not be loaded" error the validators produce.
class LoadedJson<T> {
  final T? value;
  final String? error;
  const LoadedJson({this.value, this.error});
}

/// The bundled lesson + Duolingo lessons loaded together.
class LessonBundle {
  final Lesson? lesson;
  final String? lessonError;
  final List<DuoLessonData> duoLessons;
  final String? duoLessonsError;
  const LessonBundle({
    this.lesson,
    this.lessonError,
    this.duoLessons = const [],
    this.duoLessonsError,
  });
}

/// The one JSON loader (review F-8): the load → `jsonDecode` →
/// `fromJson` → `validate` → value-or-error shape used to be
/// written three times (`loadLesson`, `loadPractice`,
/// `loadExamPrep`). Now it is written once, over one cache map
/// keyed by asset path, and the three call sites are thin
/// assignments in [AppState].
///
/// The bundled files are immutable per app build, so a successful
/// read is cached: "Try again" after a failed load re-parses the
/// same bytes instead of re-reading the bundle, and a transient
/// read failure is not cached (the `??=` only stores a successful
/// read), so a real retry still re-reads. This also keeps widget
/// tests fast: in the test environment a second
/// `rootBundle.loadString` for the same asset never completes when
/// awaited without a pump, so tests share the first successful
/// read.
class ContentLoader {
  static final Map<String, String> _cache = {};

  /// All Duolingo lesson files (A1-01..A1-10): Theme 5 Food &
  /// Restaurant (lessons 1–5) then Theme 6 Transport & Directions
  /// (lessons 1–5). Every file is validated on load; a bad file is
  /// skipped with an error instead of crashing the app.
  static const List<String> duoLessonFiles = [
    'lib/data/lesson_a1_01_duo.json',
    'lib/data/lesson_a1_02_duo.json',
    'lib/data/lesson_a1_03_duo.json',
    'lib/data/lesson_a1_04_duo.json',
    'lib/data/lesson_a1_05_duo.json',
    'lib/data/lesson_a1_06_duo.json',
    'lib/data/lesson_a1_07_duo.json',
    'lib/data/lesson_a1_08_duo.json',
    'lib/data/lesson_a1_09_duo.json',
    'lib/data/lesson_a1_10_duo.json',
  ];

  Future<String> _read(String path) async =>
      _cache[path] ??= await rootBundle.loadString(path);

  Future<LoadedJson<T>> _loadValidated<T>(
    String path,
    T Function(Map<String, dynamic>) parse,
    String? Function(T) validate,
    String loadErrorLabel,
  ) async {
    try {
      final raw = await _read(path);
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final parsed = parse(data);
      final error = validate(parsed);
      if (error != null) return LoadedJson<T>(error: error);
      return LoadedJson<T>(value: parsed);
    } catch (e) {
      return LoadedJson<T>(error: '$loadErrorLabel: $e');
    }
  }

  Future<LoadedJson<List<T>>> _loadValidatedList<T>(
    String path,
    String key,
    T Function(Map<String, dynamic>) parse,
    String? Function(T) validate,
    String loadErrorLabel,
  ) async {
    try {
      final raw = await _read(path);
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final parsed = (data[key] as List)
          .map((e) => parse(e as Map<String, dynamic>))
          .toList();
      for (final item in parsed) {
        final error = validate(item);
        if (error != null) return LoadedJson<List<T>>(error: error);
      }
      return LoadedJson<List<T>>(value: parsed);
    } catch (e) {
      return LoadedJson<List<T>>(error: '$loadErrorLabel: $e');
    }
  }

  /// The lesson + all Duolingo lessons. A bad lesson file never
  /// hides the lesson itself, and a bad Duolingo file is skipped
  /// with an error instead of hiding the good lessons.
  Future<LessonBundle> loadLessonBundle() async {
    final lessonResult = await _loadValidated<Lesson>(
      'lib/data/lesson_a1_01.json',
      Lesson.fromJson,
      (parsed) => parsed.validate(),
      'This lesson could not be loaded',
    );
    final duoLessons = <DuoLessonData>[];
    String? duoLessonsError;
    for (final path in duoLessonFiles) {
      final result = await _loadValidated<DuoLessonData>(
        path,
        DuoLessonData.fromJson,
        (parsed) => parsed.validate(),
        'Duolingo exercises could not be loaded',
      );
      if (result.error != null) {
        duoLessonsError ??= result.error;
      } else if (result.value != null) {
        duoLessons.add(result.value!);
      }
    }
    return LessonBundle(
      lesson: lessonResult.value,
      lessonError: lessonResult.error,
      duoLessons: duoLessons,
      duoLessonsError: duoLessonsError,
    );
  }

  /// Mock DET practice questions (original, Duolingo-style).
  Future<LoadedJson<List<DetPracticeQuestion>>> loadPractice() =>
      _loadValidatedList<DetPracticeQuestion>(
        'lib/data/det_practice.json',
        'questions',
        DetPracticeQuestion.fromJson,
        (q) => q.validate(),
        'Practice test could not be loaded',
      );

  /// Exam Prep units (DET preparation lessons).
  Future<LoadedJson<List<ExamPrepUnit>>> loadExamPrep() =>
      _loadValidatedList<ExamPrepUnit>(
        'lib/data/exam_prep.json',
        'units',
        ExamPrepUnit.fromJson,
        (u) => u.validate(),
        'Exam Prep lessons could not be loaded',
      );
}
