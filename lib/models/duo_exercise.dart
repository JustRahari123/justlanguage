/// Duolingo-style exercises for JustLanguage.
///
/// English–French core, PLUS a Malagasy translation choice (locked
/// 2026-12-07). Every exercise carries a Malagasy translation
/// alongside the French one (`*_mg` fields): the user chooses the
/// translation language — French (default) or Malagasy — and the
/// player shows that translation. Malagasy is a translation choice
/// for the same lessons, never a separate track. All sentences are
/// original JustLanguage content, built from the lesson's own
/// dialogue/words/grammar — nothing is copied from Duolingo, only
/// its pedagogy (one small question at a time, instant feedback,
/// hearts, XP).
///
/// Exercise types: listen_choose, translate_en_fr, translate_fr_en,
/// match, fill_blank, choose_sentence, speak, word_order.
enum DuoExerciseType {
  listenChoose,
  translateEnFr,
  translateFrEn,
  match,
  fillBlank,
  chooseSentence,
  speak,
  wordOrder,
}

DuoExerciseType duoTypeFromString(String value) => switch (value) {
      'listen_choose' => DuoExerciseType.listenChoose,
      'translate_en_fr' => DuoExerciseType.translateEnFr,
      'translate_fr_en' => DuoExerciseType.translateFrEn,
      'match' => DuoExerciseType.match,
      'fill_blank' => DuoExerciseType.fillBlank,
      'choose_sentence' => DuoExerciseType.chooseSentence,
      'speak' => DuoExerciseType.speak,
      'word_order' => DuoExerciseType.wordOrder,
      _ => throw ArgumentError('Unknown Duolingo exercise type: $value'),
    };

class DuoPair {
  final String en;
  final String fr;
  final String mg;
  const DuoPair({required this.en, required this.fr, required this.mg});
  factory DuoPair.fromJson(Map<String, dynamic> j) => DuoPair(
        en: j['en'] as String,
        fr: j['fr'] as String,
        mg: j['mg'] as String? ?? '',
      );
}

class DuoExercise {
  final String id;
  final DuoExerciseType type;
  final String prompt;
  final String? audioText;
  final String? sentence;
  final List<String> options;
  final int? correctIndex;
  final List<DuoPair> pairs;
  final List<String> words;
  final List<String> correctOrder;
  final String explanation;

  /// Malagasy translations, alongside the French ones. The user
  /// chooses the translation language (French default, Malagasy
  /// optional); the player shows the chosen one. Every exercise
  /// must carry these — validation enforces it.
  final String promptMg;
  final String explanationMg;
  final List<String> optionsMg;
  final String? sentenceMg;
  final String? audioTextMg;
  final String? correctMg;
  final List<String> wordsMg;

  const DuoExercise({
    required this.id,
    required this.type,
    required this.prompt,
    this.audioText,
    this.sentence,
    this.options = const [],
    this.correctIndex,
    this.pairs = const [],
    this.words = const [],
    this.correctOrder = const [],
    required this.explanation,
    this.promptMg = '',
    this.explanationMg = '',
    this.optionsMg = const [],
    this.sentenceMg,
    this.audioTextMg,
    this.correctMg,
    this.wordsMg = const [],
  });

  factory DuoExercise.fromJson(Map<String, dynamic> j) {
    final type = duoTypeFromString(j['type'] as String);
    return DuoExercise(
      id: j['id'] as String,
      type: type,
      prompt: j['prompt'] as String,
      audioText: j['audio_text'] as String?,
      sentence: j['sentence'] as String?,
      options: (j['options'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      correctIndex: j['correct_index'] as int?,
      pairs: (j['pairs'] as List?)
              ?.map((e) => DuoPair.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      words: (j['words'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      correctOrder: (j['correct_order'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      explanation: j['explanation'] as String? ?? '',
      promptMg: j['prompt_mg'] as String? ?? '',
      explanationMg: j['explanation_mg'] as String? ?? '',
      optionsMg: (j['options_mg'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      sentenceMg: j['sentence_mg'] as String?,
      audioTextMg: j['audio_text_mg'] as String?,
      correctMg: j['correct_mg'] as String?,
      wordsMg: (j['words_mg'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
    );
  }

  /// Text the voice speaks for this exercise, if any.
  String? get speakText => audioText;

  /// Returns null when valid, otherwise a human-readable error.
  String? validate() {
    if (id.isEmpty || prompt.isEmpty) return 'Exercise is missing an id or prompt.';
    // Malagasy translation is required on every exercise — the user
    // can choose Malagasy as the translation language at any time.
    if (promptMg.isEmpty) return 'Exercise $id is missing its Malagasy prompt.';
    if (explanationMg.isEmpty) return 'Exercise $id is missing its Malagasy explanation.';
    if (options.isNotEmpty && optionsMg.length != options.length) {
      return 'Exercise $id: Malagasy options must match the options, one for one.';
    }
    switch (type) {
      case DuoExerciseType.listenChoose:
      case DuoExerciseType.translateEnFr:
      case DuoExerciseType.translateFrEn:
      case DuoExerciseType.chooseSentence:
        if (options.length < 3 || options.length > 4) {
          return 'Exercise $id must have 3–4 options.';
        }
        if (correctIndex == null ||
            correctIndex! < 0 ||
            correctIndex! >= options.length) {
          return 'Exercise $id has a bad correct answer.';
        }
        if (type == DuoExerciseType.listenChoose &&
            (audioText == null || audioText!.isEmpty)) {
          return 'Exercise $id is a listening exercise with no audio text.';
        }
      case DuoExerciseType.match:
        if (pairs.length != 4) return 'Exercise $id must have exactly 4 pairs.';
        final ens = pairs.map((p) => p.en).toSet();
        final frs = pairs.map((p) => p.fr).toSet();
        if (ens.length != 4 || frs.length != 4) {
          return 'Exercise $id has duplicate match words.';
        }
        for (final p in pairs) {
          if (p.en.isEmpty || p.fr.isEmpty || p.mg.isEmpty) {
            return 'Exercise $id has an empty match pair — every pair needs English, French and Malagasy.';
          }
        }
      case DuoExerciseType.fillBlank:
        if (sentence == null || !sentence!.contains('___')) {
          return 'Exercise $id must have a sentence with ___.';
        }
        if (options.length < 3 || options.length > 4) {
          return 'Exercise $id must have 3–4 options.';
        }
        if (correctIndex == null ||
            correctIndex! < 0 ||
            correctIndex! >= options.length) {
          return 'Exercise $id has a bad correct answer.';
        }
      case DuoExerciseType.speak:
        if (audioText == null || audioText!.isEmpty) {
          return 'Exercise $id is a speaking exercise with no line to say.';
        }
        if (audioTextMg == null || audioTextMg!.isEmpty) {
          return 'Exercise $id is missing the Malagasy translation of its line.';
        }
      case DuoExerciseType.wordOrder:
        if (words.length < 3) return 'Exercise $id needs at least 3 words.';
        if (wordsMg.length != words.length) {
          return 'Exercise $id: every word needs a Malagasy gloss.';
        }
        if (correctMg == null || correctMg!.isEmpty) {
          return 'Exercise $id is missing the Malagasy translation of the correct sentence.';
        }
        if (correctOrder.length != words.length) {
          return 'Exercise $id: correct order must use every word once.';
        }
        final sortedWords = [...words]..sort();
        final sortedOrder = [...correctOrder]..sort();
        for (var i = 0; i < sortedWords.length; i++) {
          if (sortedWords[i] != sortedOrder[i]) {
            return 'Exercise $id: correct order is not the word bank.';
          }
        }
    }
    return null;
  }
}

class DuoLessonData {
  final String lessonId;
  final String title;
  final String goal;
  final String level;
  final int theme;
  final String targetLanguage;
  final String baseLanguage;
  final int freeExerciseCount;
  final int startingHearts;
  final int xpPerExercise;
  final int dailyGoalXp;
  final List<DuoExercise> exercises;

  const DuoLessonData({
    required this.lessonId,
    required this.title,
    required this.goal,
    required this.level,
    required this.theme,
    required this.targetLanguage,
    required this.baseLanguage,
    required this.freeExerciseCount,
    required this.startingHearts,
    required this.xpPerExercise,
    required this.dailyGoalXp,
    required this.exercises,
  });

  factory DuoLessonData.fromJson(Map<String, dynamic> j) => DuoLessonData(
        lessonId: j['lesson_id'] as String,
        title: j['title'] as String,
        goal: j['goal'] as String,
        level: j['level'] as String,
        theme: j['theme'] as int,
        targetLanguage: j['target_language'] as String,
        baseLanguage: j['base_language'] as String,
        freeExerciseCount: j['free_exercise_count'] as int,
        startingHearts: j['starting_hearts'] as int,
        xpPerExercise: j['xp_per_exercise'] as int,
        dailyGoalXp: j['daily_goal_xp'] as int,
        exercises: (j['exercises'] as List)
            .map((e) => DuoExercise.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  int get totalXp => exercises.length * xpPerExercise;

  /// Returns null when valid, otherwise a human-readable error.
  String? validate() {
    if (lessonId.isEmpty || title.isEmpty || goal.isEmpty) {
      return 'Duolingo lesson is missing an id, title or goal.';
    }
    // English lessons only (locked 2026-12-07): the target is always
    // English, the base/translation language is French. Malagasy is
    // a translation choice on top of it (the *_mg fields), never a
    // separate target or track. There is no French-target track.
    if (targetLanguage != 'english') {
      return 'JustLanguage teaches English only.';
    }
    if (baseLanguage != 'french') {
      return 'The base language of English lessons is French.';
    }
    // Main lessons have exactly 12 exercises; Exam Prep units are
    // shorter (3 exercises) and are paid-only, so freeExerciseCount
    // may be 0 there. Anything outside 3-12 is a data mistake.
    if (exercises.length < 3 || exercises.length > 12) {
      return 'A Duolingo lesson must have 3-12 exercises, found ${exercises.length}.';
    }
    if (freeExerciseCount < 0 || freeExerciseCount >= exercises.length) {
      return 'Free exercise count must be less than the exercise count.';
    }
    if (startingHearts < 1 || startingHearts > DuoProgress.maxHearts) {
      return 'Hearts must be 1–${DuoProgress.maxHearts}.';
    }
    for (final e in exercises) {
      final error = e.validate();
      if (error != null) return error;
    }
    final ids = exercises.map((e) => e.id).toSet();
    if (ids.length != exercises.length) return 'Exercise ids must be unique.';
    return null;
  }
}

/// Pure lesson progress — hearts, XP, position. No UI, no audio, so
/// it is fully unit-testable. One exercise = one record call.
class DuoProgress {
  /// Maximum hearts a lesson starts with (locked economy: 5 hearts,
  /// −1 per wrong answer, 10-point refill). The single source for
  /// the hearts-max number — the default, the validator and the
  /// player's display all read this, never a literal 5.
  static const int maxHearts = 5;

  final int total;
  final int startingHearts;
  final int xpPerExercise;
  int index = 0;
  int hearts;
  int xp = 0;
  int correctCount = 0;
  int wrongCount = 0;

  DuoProgress({
    required this.total,
    this.startingHearts = maxHearts,
    this.xpPerExercise = 2,
  }) : hearts = startingHearts;

  bool get isComplete => index >= total;
  bool get isFailed => hearts <= 0;
  bool get isDone => isComplete || isFailed;

  /// Record one exercise. Correct on the first try earns XP and
  /// moves the lesson on. A wrong answer costs one heart and does
  /// NOT move the lesson on: the learner stays on the SAME
  /// exercise and retries it (2026-12-08). Staying put is what
  /// makes a wrong answer on the LAST exercise retriable — if
  /// [record] advanced past it, the lesson would read complete
  /// with the last answer wrong and the retry button would never
  /// be shown. Retrying costs no extra heart; only a new wrong
  /// Check costs another heart.
  void record(bool correctFirstTry) {
    if (isDone) return;
    if (correctFirstTry) {
      xp += xpPerExercise;
      correctCount++;
      index++;
    } else {
      hearts--;
      wrongCount++;
    }
  }

  void reset() {
    index = 0;
    hearts = startingHearts;
    xp = 0;
    correctCount = 0;
    wrongCount = 0;
  }
}
