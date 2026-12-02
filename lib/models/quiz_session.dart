import 'quiz_question.dart';

class QuizSession {
  final List<QuizQuestion> questions;
  final String subjectName;
  final String sourceFileName;
  int currentIndex;
  bool completed;

  QuizSession({
    required this.questions,
    required this.subjectName,
    required this.sourceFileName,
    this.currentIndex = 0,
    this.completed = false,
  });

  int get totalQuestions => questions.length;
  
  QuizQuestion get currentQuestion => questions[currentIndex];
  
  int get score {
    return questions.where((q) => q.isAnswered && q.isCorrect).length;
  }

  int get answeredCount {
    return questions.where((q) => q.isAnswered).length;
  }

  double get percentage {
    if (totalQuestions == 0) return 0.0;
    return (score / totalQuestions) * 100;
  }

  void submitAnswer(int answerIndex) {
    if (currentIndex < questions.length) {
      questions[currentIndex].userAnswer = answerIndex;
    }
  }

  bool nextQuestion() {
    if (currentIndex < questions.length - 1) {
      currentIndex++;
      return true;
    } else {
      completed = true;
      return false;
    }
  }

  bool get hasNextQuestion => currentIndex < questions.length - 1;

  Map<String, dynamic> toJson() {
    return {
      'questions': questions.map((q) => q.toJson()).toList(),
      'subjectName': subjectName,
      'sourceFileName': sourceFileName,
      'currentIndex': currentIndex,
      'completed': completed,
    };
  }

  factory QuizSession.fromJson(Map<String, dynamic> json) {
    return QuizSession(
      questions: (json['questions'] as List)
          .map((q) => QuizQuestion.fromJson(Map<String, dynamic>.from(q as Map)))
          .toList(),
      subjectName: json['subjectName'] as String,
      sourceFileName: json['sourceFileName'] as String,
      currentIndex: json['currentIndex'] as int? ?? 0,
      completed: json['completed'] as bool? ?? false,
    );
  }
}
