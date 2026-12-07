/// Lesson model for JustLanguage v0.1.
/// Content is data (JSON), never hard-coded UI text.
/// Validates the locked Free/Pro split before any screen renders it.
class DialogueLine {
  final String speaker;
  final String role;
  final String en;
  final String fr;
  final String mg;
  const DialogueLine({required this.speaker, required this.role, required this.en, required this.fr, required this.mg});
  factory DialogueLine.fromJson(Map<String, dynamic> j) => DialogueLine(
        speaker: j['speaker'] as String, role: j['role'] as String,
        en: j['en'] as String, fr: j['fr'] as String, mg: j['mg'] as String);
}

class WordItem {
  final String word, pronunciation, fr, mg, exampleEn, exampleFr, exampleMg, access;
  const WordItem({required this.word, required this.pronunciation, required this.fr, required this.mg, required this.exampleEn, required this.exampleFr, required this.exampleMg, required this.access});
  bool get isFree => access == 'free_teaser';
  factory WordItem.fromJson(Map<String, dynamic> j) => WordItem(
        word: j['word'] as String, pronunciation: j['pronunciation'] as String,
        fr: j['fr'] as String, mg: j['mg'] as String,
        exampleEn: j['example_en'] as String, exampleFr: j['example_fr'] as String,
        exampleMg: j['example_mg'] as String, access: j['access'] as String);
}

class QuizQuestion {
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  const QuizQuestion({required this.question, required this.options, required this.correctIndex, required this.explanation});
  factory QuizQuestion.fromJson(Map<String, dynamic> j) => QuizQuestion(
        question: j['question'] as String,
        options: (j['options'] as List).map((e) => e.toString()).toList(),
        correctIndex: j['correct_index'] as int,
        explanation: j['explanation'] as String? ?? '');
}

class GrammarRule {
  final String rule, explanationEn, explanationFr, explanationMg, commonMistake;
  final List<String> examples;
  const GrammarRule({required this.rule, required this.explanationEn, required this.explanationFr, required this.explanationMg, required this.commonMistake, required this.examples});
  factory GrammarRule.fromJson(Map<String, dynamic> j) => GrammarRule(
        rule: j['rule'] as String, explanationEn: j['explanation_en'] as String,
        explanationFr: j['explanation_fr'] as String, explanationMg: j['explanation_mg'] as String,
        commonMistake: j['common_mistake'] as String,
        examples: (j['examples'] as List).map((e) => e.toString()).toList());
}

class Lesson {
  final String lessonId, track, level, title, situation, goal;
  final int theme, lessonNumber, durationMinutes, teaserMinutes, xp;
  final List<DialogueLine> dialogue;
  final List<WordItem> words;
  final GrammarRule grammar;
  final List<String> speakLines;
  final List<QuizQuestion> quiz;
  final List<QuizQuestion> dailyQuiz;
  final List<QuizQuestion> placementQuestions;

  const Lesson({required this.lessonId, required this.track, required this.level, required this.title, required this.situation, required this.goal, required this.theme, required this.lessonNumber, required this.durationMinutes, required this.teaserMinutes, required this.xp, required this.dialogue, required this.words, required this.grammar, required this.speakLines, required this.quiz, required this.dailyQuiz, required this.placementQuestions});

  List<WordItem> get freeWords => words.where((w) => w.isFree).toList();
  List<WordItem> get proWords => words.where((w) => !w.isFree).toList();

  factory Lesson.fromJson(Map<String, dynamic> j) => Lesson(
        lessonId: j['lesson_id'] as String, track: j['track'] as String,
        level: j['level'] as String, title: j['title'] as String,
        situation: j['situation'] as String, goal: j['goal'] as String,
        theme: j['theme'] as int, lessonNumber: j['lesson_number'] as int,
        durationMinutes: j['duration_minutes'] as int, teaserMinutes: j['teaser_minutes'] as int,
        xp: j['xp'] as int,
        dialogue: (j['dialogue'] as List).map((e) => DialogueLine.fromJson(e as Map<String, dynamic>)).toList(),
        words: (j['words'] as List).map((e) => WordItem.fromJson(e as Map<String, dynamic>)).toList(),
        grammar: GrammarRule.fromJson(j['grammar'] as Map<String, dynamic>),
        speakLines: (j['speak_lines'] as List).map((e) => e.toString()).toList(),
        quiz: (j['quiz'] as List).map((e) => QuizQuestion.fromJson(e as Map<String, dynamic>)).toList(),
        dailyQuiz: (j['daily_quiz'] as List).map((e) => QuizQuestion.fromJson(e as Map<String, dynamic>)).toList(),
        placementQuestions: (j['placement_questions'] as List).map((e) => QuizQuestion.fromJson(e as Map<String, dynamic>)).toList(),
      );

  /// Returns null when valid, otherwise a human-readable error.
  /// Called before rendering — a bad lesson never crashes the app.
  String? validate() {
    if (lessonId.isEmpty || title.isEmpty || goal.isEmpty) return 'Missing lesson id, title or goal.';
    if (dialogue.isEmpty) return 'Dialogue is empty.';
    if (words.length != 8) return 'Lesson must have exactly 8 words, found ${words.length}.';
    if (freeWords.length != 3) return 'Free teaser must have exactly 3 words, found ${freeWords.length}.';
    if (proWords.length != 5) return 'Pro must have exactly 5 words, found ${proWords.length}.';
    if (quiz.length != 5) return 'Full quiz must have exactly 5 questions.';
    if (dailyQuiz.length != 5) return 'Daily quiz must have exactly 5 questions.';
    for (final q in [...quiz, ...dailyQuiz, ...placementQuestions]) {
      if (q.options.length < 2 || q.options.length > 4) return 'Quiz question must have 2–4 options: ${q.question}';
      if (q.correctIndex < 0 || q.correctIndex >= q.options.length) return 'Quiz question has a bad correct answer: ${q.question}';
    }
    for (final w in words) {
      if (w.word.isEmpty || w.fr.isEmpty || w.mg.isEmpty || w.exampleEn.isEmpty) return 'Word is missing a translation or example: ${w.word}';
    }
    return null;
  }
}
