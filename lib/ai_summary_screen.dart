import 'package:flutter/material.dart';
import 'models/ai_summary.dart';

class AiSummaryScreen extends StatelessWidget {
  static const Color _bg = Color.fromARGB(255, 5, 7, 14);
  static const Color _dark = Color.fromARGB(255, 5, 14, 36);
  static const Color _light = Color.fromARGB(255, 197, 215, 255);
  static const Color _card = Color.fromARGB(255, 168, 196, 255);

  final AiSummary summary;
  final VoidCallback? onRegenerate;
  final VoidCallback? onSaveToNotes;

  const AiSummaryScreen({
    super.key,
    required this.summary,
    this.onRegenerate,
    this.onSaveToNotes,
  });

  @override
  Widget build(BuildContext context) {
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
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: _light),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'AI Summary',
            style: TextStyle(
              color: _light,
              fontFamily: 'DMSans',
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Source file name
                Text(
                  summary.sourceFileName,
                  style: const TextStyle(
                    color: _light,
                    fontFamily: 'DMSans',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Generated ${_formatTimestamp(summary.timestamp)}',
                  style: TextStyle(
                    color: _light.withValues(alpha: 0.7),
                    fontFamily: 'DMSans',
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 24),

                // Core Concepts Section
                _buildSectionCard(
                  title: 'Core Concepts',
                  icon: Icons.lightbulb_outline,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: summary.coreConcepts
                        .map((concept) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    '• ',
                                    style: TextStyle(
                                      color: _dark,
                                      fontFamily: 'DMSans',
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      concept,
                                      style: const TextStyle(
                                        color: _dark,
                                        fontFamily: 'DMSans',
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 20),

                // Key Terminology Section
                _buildSectionCard(
                  title: 'Key Terminology',
                  icon: Icons.book_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: summary.keyTerminology
                        .map((item) => Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item['term'] ?? '',
                                    style: const TextStyle(
                                      color: _dark,
                                      fontFamily: 'DMSans',
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item['definition'] ?? '',
                                    style: const TextStyle(
                                      color: _dark,
                                      fontFamily: 'DMSans',
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 20),

                // Exam Hints Section (Highlighted)
                _buildSectionCard(
                  title: 'Exam Hints',
                  icon: Icons.school_outlined,
                  highlighted: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: summary.examHints
                        .map((hint) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    '📌 ',
                                    style: TextStyle(fontSize: 16),
                                  ),
                                  Expanded(
                                    child: Text(
                                      hint,
                                      style: const TextStyle(
                                        color: _dark,
                                        fontFamily: 'DMSans',
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 32),

                // Action Buttons
                Row(
                  children: [
                    if (onRegenerate != null)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onRegenerate,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _light,
                            side: const BorderSide(color: _light, width: 2),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.refresh),
                          label: const Text(
                            'Regenerate',
                            style: TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    if (onRegenerate != null && onSaveToNotes != null)
                      const SizedBox(width: 12),
                    if (onSaveToNotes != null)
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: onSaveToNotes,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _light,
                            foregroundColor: _dark,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.save_outlined),
                          label: const Text(
                            'Save to Notes',
                            style: TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
    bool highlighted = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: highlighted ? _light : _card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: _dark, size: 24),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  color: _dark,
                  fontFamily: 'DMSans',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes} min ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours} hr ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }
}
