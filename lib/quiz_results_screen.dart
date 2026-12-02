import 'package:flutter/material.dart';
import 'models/quiz_session.dart';

class QuizResultsScreen extends StatelessWidget {
  final QuizSession session;

  const QuizResultsScreen({super.key, required this.session});

  static const Color _bg = Color.fromARGB(255, 5, 7, 14);
  static const Color _dark = Color.fromARGB(255, 5, 14, 36);
  static const Color _light = Color.fromARGB(255, 197, 215, 255);
  static const Color _card = Color.fromARGB(255, 168, 196, 255);
  static const Color _red = Color.fromARGB(255, 235, 87, 60);
  static const Color _green = Color(0xFF4CAF50);

  @override
  Widget build(BuildContext context) {
    final percentage = session.percentage;
    final isPassing = percentage >= 60;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_bg, Color.fromARGB(255, 0, 60, 160)],
          stops: [0.55, 1.0],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close, color: _light),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Text(
                        'Quiz Results',
                        style: TextStyle(
                          color: _light,
                          fontFamily: 'DMSans',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(width: 48), // Balance the close button
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  children: [
                    const SizedBox(height: 20),

                    // Score card
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: _card.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _light.withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            isPassing ? '🎉' : '📚',
                            style: const TextStyle(fontSize: 48),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            isPassing ? 'Well Done!' : 'Keep Studying!',
                            style: const TextStyle(
                              color: _light,
                              fontFamily: 'DMSans',
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            session.subjectName,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontFamily: 'DMSans',
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${session.score}',
                                style: TextStyle(
                                  color: isPassing ? _green : _red,
                                  fontFamily: 'DMSans',
                                  fontSize: 48,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: Text(
                                  ' / ${session.totalQuestions}',
                                  style: const TextStyle(
                                    color: _light,
                                    fontFamily: 'DMSans',
                                    fontSize: 24,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${percentage.toStringAsFixed(1)}%',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontFamily: 'DMSans',
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Review section
                    const Text(
                      'Review Questions',
                      style: TextStyle(
                        color: _light,
                        fontFamily: 'DMSans',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Questions list
                    for (int i = 0; i < session.questions.length; i++)
                      _buildQuestionReview(i + 1, session.questions[i]),

                    const SizedBox(height: 100),
                  ],
                ),
              ),

              // Action buttons
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _light,
                          side: const BorderSide(color: _light),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Done',
                          style: TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionReview(int number, question) {
    final isCorrect = question.isCorrect;
    final userAnswer = question.userAnswer;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _dark.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isCorrect ? _green : _red,
            width: 2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCorrect ? _green : _red,
                  ),
                  child: Center(
                    child: Text(
                      '$number',
                      style: const TextStyle(
                        color: Colors.white,
                        fontFamily: 'DMSans',
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    question.question,
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'DMSans',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // User's answer
            if (userAnswer != null) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    isCorrect ? Icons.check_circle : Icons.cancel,
                    color: isCorrect ? _green : _red,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Your answer: ${question.options[userAnswer]}',
                      style: TextStyle(
                        color: isCorrect ? _green : _red,
                        fontFamily: 'DMSans',
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ],

            // Correct answer if user was wrong
            if (!isCorrect) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle,
                    color: _green,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Correct answer: ${question.options[question.correctIndex]}',
                      style: const TextStyle(
                        color: _green,
                        fontFamily: 'DMSans',
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 8),
            Text(
              question.explanation,
              style: const TextStyle(
                color: Colors.white60,
                fontFamily: 'DMSans',
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
