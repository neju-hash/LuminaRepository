import 'package:flutter/material.dart';
import 'models/quiz_session.dart';
import 'models/quiz_question.dart';
import 'quiz_results_screen.dart';
import 'app_state.dart';

class QuizScreen extends StatefulWidget {
  final QuizSession session;

  const QuizScreen({super.key, required this.session});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  static const Color _bg = Color.fromARGB(255, 5, 7, 14);
  static const Color _dark = Color.fromARGB(255, 5, 14, 36);
  static const Color _light = Color.fromARGB(255, 197, 215, 255);
  static const Color _card = Color.fromARGB(255, 168, 196, 255);
  static const Color _red = Color.fromARGB(255, 235, 87, 60);
  static const Color _green = Color(0xFF4CAF50);

  int? _selectedOption;
  bool _showExplanation = false;

  @override
  Widget build(BuildContext context) {
    final question = widget.session.currentQuestion;
    final progress = (widget.session.currentIndex + 1) / widget.session.totalQuestions;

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
                      icon: const Icon(Icons.arrow_back, color: _light),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Quiz · ${widget.session.subjectName}',
                            style: const TextStyle(
                              color: _light,
                              fontFamily: 'DMSans',
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${widget.session.currentIndex + 1}/${widget.session.totalQuestions}',
                            style: const TextStyle(
                              color: _light,
                              fontFamily: 'DMSans',
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Progress bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: _dark,
                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFFFEB3B)),
                    minHeight: 8,
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Question and options
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  children: [
                    // Question card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: _card.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _light.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        question.question,
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: 'DMSans',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Options
                    for (int i = 0; i < question.options.length; i++)
                      _buildOption(i, question.options[i], question),

                    // Explanation
                    if (_showExplanation) ...[
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _dark.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _light.withValues(alpha: 0.3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _selectedOption == question.correctIndex
                                  ? 'Correct!'
                                  : 'Incorrect',
                              style: TextStyle(
                                color: _selectedOption == question.correctIndex
                                    ? _green
                                    : _red,
                                fontFamily: 'DMSans',
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              question.explanation,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontFamily: 'DMSans',
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 100),
                  ],
                ),
              ),

              // Next button
              if (_showExplanation)
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _onNext,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _dark,
                        foregroundColor: _light,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        widget.session.hasNextQuestion
                            ? 'Next question'
                            : 'View results',
                        style: const TextStyle(
                          fontFamily: 'DMSans',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOption(int index, String text, QuizQuestion question) {
    final isSelected = _selectedOption == index;
    final isCorrect = index == question.correctIndex;
    final showFeedback = _showExplanation;

    Color borderColor = _light.withValues(alpha: 0.5);
    Color backgroundColor = _dark.withValues(alpha: 0.6);

    if (showFeedback) {
      if (isSelected && !isCorrect) {
        // User selected wrong answer - red border
        borderColor = _red;
        backgroundColor = _red.withValues(alpha: 0.2);
      } else if (isCorrect) {
        // Correct answer - green border
        borderColor = _green;
        backgroundColor = _green.withValues(alpha: 0.2);
      }
    } else if (isSelected) {
      // Selected but not submitted yet - blue highlight
      borderColor = _card;
      backgroundColor = _card.withValues(alpha: 0.3);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: GestureDetector(
        onTap: _showExplanation ? null : () => _onSelectOption(index),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: borderColor,
              width: showFeedback && (isSelected || isCorrect) ? 2 : 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: showFeedback && (isSelected || isCorrect)
                        ? (isCorrect ? _green : _red)
                        : _light.withValues(alpha: 0.5),
                    width: 2,
                  ),
                  color: isSelected
                      ? (showFeedback
                          ? (isCorrect ? _green : _red)
                          : _card)
                      : Colors.transparent,
                ),
                child: isSelected
                    ? Icon(
                        Icons.circle,
                        size: 12,
                        color: showFeedback
                            ? Colors.white
                            : _dark,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'DMSans',
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onSelectOption(int index) {
    setState(() {
      _selectedOption = index;
      _showExplanation = true;
    });
    widget.session.submitAnswer(index);
  }

  void _onNext() {
    if (widget.session.hasNextQuestion) {
      setState(() {
        widget.session.nextQuestion();
        _selectedOption = null;
        _showExplanation = false;
      });
    } else {
      // Quiz completed - save to history and show results
      AppState.instance.addQuizToHistory({
        'subjectName': widget.session.subjectName,
        'sourceFileName': widget.session.sourceFileName,
        'score': widget.session.score,
        'totalQuestions': widget.session.totalQuestions,
        'percentage': widget.session.percentage,
      });

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => QuizResultsScreen(session: widget.session),
        ),
      );
    }
  }
}
