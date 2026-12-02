class AiSummary {
  final List<String> coreConcepts;
  final List<Map<String, String>> keyTerminology;
  final List<String> examHints;
  final DateTime timestamp;
  final String sourceFileName;

  AiSummary({
    required this.coreConcepts,
    required this.keyTerminology,
    required this.examHints,
    required this.timestamp,
    required this.sourceFileName,
  });

  /// Create from JSON (for loading from cache)
  factory AiSummary.fromJson(Map<String, dynamic> json) {
    return AiSummary(
      coreConcepts: List<String>.from(json['coreConcepts'] ?? []),
      keyTerminology: (json['keyTerminology'] as List<dynamic>)
          .map((item) => Map<String, String>.from(item as Map))
          .toList(),
      examHints: List<String>.from(json['examHints'] ?? []),
      timestamp: DateTime.parse(json['timestamp'] as String),
      sourceFileName: json['sourceFileName'] as String,
    );
  }

  /// Convert to JSON (for saving to cache)
  Map<String, dynamic> toJson() {
    return {
      'coreConcepts': coreConcepts,
      'keyTerminology': keyTerminology,
      'examHints': examHints,
      'timestamp': timestamp.toIso8601String(),
      'sourceFileName': sourceFileName,
    };
  }

  /// Create from AI API response
  factory AiSummary.fromApiResponse(
    Map<String, dynamic> apiResponse,
    String sourceFileName,
  ) {
    return AiSummary(
      coreConcepts: List<String>.from(apiResponse['coreConcepts'] ?? []),
      keyTerminology: (apiResponse['keyTerminology'] as List<dynamic>)
          .map((item) => Map<String, String>.from(item as Map))
          .toList(),
      examHints: List<String>.from(apiResponse['examHints'] ?? []),
      timestamp: DateTime.now(),
      sourceFileName: sourceFileName,
    );
  }
}
