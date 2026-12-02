import 'package:flutter/foundation.dart';

import 'models/subject_schedule.dart';
import 'vault_storage.dart';

/// Holds what the user confirmed (name, semester, GWA, schedules).
///
/// Everything is saved to Documents/Lumina/profile.json (see
/// vault_storage.dart), so it comes back after a restart or reinstall.
/// It is a ChangeNotifier, so the dashboard updates by itself after any save.
class AppState extends ChangeNotifier {
  AppState._();
  static final AppState instance = AppState._();

  String userName = '';

  /// e.g. "1st Sem 2026-2027" (null = the dashboard shows "Add Sem")
  String? semester;

  /// Last GWA computed in the calculator (null = not computed yet)
  double? gwa;

  /// Saved subject names (kept in profile.json)
  List<String> savedSubjects = [];

  /// Every class card (one per day), saved in profile.json
  List<SubjectSchedule> schedules = [];

  /// AI API configuration
  String? aiApiKey;
  String? aiApiProvider;

  /// Quiz history - completed quiz sessions
  List<Map<String, dynamic>> quizHistory = [];

  /// Subject names for the calculator and the file manager. A subject with
  /// both a lecture card and a lab card is counted once.
  List<String> get subjects => schedules
      .map((s) => s.subjectName.trim())
      .where((name) => name.isNotEmpty)
      .toSet()
      .toList();

  /// Reads profile.json. Call once when the app starts.
  Future<void> load() async {
    final data = await VaultStorage.instance.loadProfile();
    userName = (data['userName'] as String?) ?? '';
    semester = data['semester'] as String?;
    gwa = (data['gwa'] as num?)?.toDouble();
    savedSubjects = List<String>.from((data['subjects'] as List?) ?? []);
    schedules = ((data['schedules'] as List?) ?? [])
        .map((e) => SubjectSchedule.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    aiApiKey = data['aiApiKey'] as String?;
    aiApiProvider = data['aiApiProvider'] as String?;
    quizHistory = List<Map<String, dynamic>>.from(
      ((data['quizHistory'] as List?) ?? []).map((e) => Map<String, dynamic>.from(e as Map))
    );
    notifyListeners();
  }

  /// Updates the screens, then writes profile.json.
  Future<void> save() async {
    savedSubjects = subjects;
    notifyListeners();
    await VaultStorage.instance.saveProfile({
      'userName': userName,
      'semester': semester,
      'gwa': gwa,
      'subjects': savedSubjects,
      'schedules': schedules.map((s) => s.toJson()).toList(),
      'aiApiKey': aiApiKey,
      'aiApiProvider': aiApiProvider,
      'quizHistory': quizHistory,
    });
  }

  /// Adds a completed quiz to history
  void addQuizToHistory(Map<String, dynamic> quizData) {
    quizHistory.add({
      ...quizData,
      'completedAt': DateTime.now().toIso8601String(),
    });
    save();
  }
}