class QuizQuestion {
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  int? userAnswer;

  QuizQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    this.userAnswer,
  }) : assert(options.length == 4, 'Quiz must have exactly 4 options'),
       assert(correctIndex >= 0 && correctIndex < 4, 'correctIndex must be 0-3');

  Map<String, dynamic> toJson() {
    return {
      'question': question,
      'options': options,
      'correctIndex': correctIndex,
      'explanation': explanation,
      'userAnswer': userAnswer,
    };
  }

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    return QuizQuestion(
      question: json['question'] as String,
      options: List<String>.from(json['options'] as List),
      correctIndex: json['correctIndex'] as int,
      explanation: json['explanation'] as String,
      userAnswer: json['userAnswer'] as int?,
    );
  }

  bool get isAnswered => userAnswer != null;
  bool get isCorrect => userAnswer == correctIndex;
}
