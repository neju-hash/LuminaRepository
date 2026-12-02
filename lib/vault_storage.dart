import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// The four grading periods. Each subject folder has one sub-folder per term.
const List<String> kTerms = ['Prelim', 'Midterm', 'Pre-finals', 'Finals'];

/// One file inside the vault.
class VaultFile {
  final File file;
  final String subject;
  final String term;
  final int size;

  VaultFile({
    required this.file,
    required this.subject,
    required this.term,
    required this.size,
  });

  String get name => p.basename(file.path);

  String get sizeLabel {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// Saves everything in a folder OUTSIDE the app:
///
///   /storage/emulated/0/Documents/Lumina/
///     profile.json              <- user name + confirmed subjects
///     Files/`<Subject>`/`<Term>`/   <- the handouts
///     Archive/`<Subject>`/`<Term>`/ <- archived handouts
///
/// Files in Documents stay on the phone when the app is uninstalled.
/// If the user denies the storage permission, it falls back to the app's own
/// folder (that one IS deleted on uninstall).
class VaultStorage {
  VaultStorage._();
  static final VaultStorage instance = VaultStorage._();

  Directory? _root;

  /// true = saved in Documents/Lumina (survives uninstall)
  bool isPublicFolder = false;

  Future<Directory> root() async {
    final existing = _root;
    if (existing != null) return existing;

    Directory? dir;
    if (Platform.isAndroid) {
      var status = await Permission.manageExternalStorage.request();
      if (!status.isGranted) {
        status = await Permission.storage.request();
      }
      if (status.isGranted) {
        try {
          final candidate = Directory('/storage/emulated/0/Documents/Lumina');
          await candidate.create(recursive: true);
          dir = candidate;
          isPublicFolder = true;
        } catch (_) {
          dir = null;
        }
      }
    }

    if (dir == null) {
      final docs = await getApplicationDocumentsDirectory();
      dir = Directory(p.join(docs.path, 'Lumina'));
      await dir.create(recursive: true);
    }

    _root = dir;
    return dir;
  }

  // ---------- Profile (name + subjects) ----------

  Future<File> _profileFile() async {
    final r = await root();
    return File(p.join(r.path, 'profile.json'));
  }

  Future<Map<String, dynamic>> loadProfile() async {
    try {
      final f = await _profileFile();
      if (!await f.exists()) return {};
      final decoded = jsonDecode(await f.readAsString());
      return Map<String, dynamic>.from(decoded as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> saveProfile(Map<String, dynamic> data) async {
    final f = await _profileFile();
    await f.writeAsString(const JsonEncoder.withIndent('  ').convert(data));
  }

  // ---------- Folders ----------

  // Removes characters that are not allowed in file or folder names
  String _safe(String name) {
    final cleaned = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
    return cleaned.isEmpty ? '_' : cleaned;
  }

  Future<Directory> _termDir(String subject, String term) async {
    final r = await root();
    final d = Directory(p.join(r.path, 'Files', _safe(subject), _safe(term)));
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  /// Makes sure every confirmed subject has its folders.
  Future<void> ensureSubjects(List<String> subjects) async {
    for (final s in subjects) {
      for (final t in kTerms) {
        await _termDir(s, t);
      }
    }
  }

  // ---------- Read ----------

  /// Files of a subject. Pass [term] to list only one term.
  Future<List<VaultFile>> listFiles(String subject, {String? term}) async {
    final terms = term == null ? kTerms : <String>[term];
    final out = <VaultFile>[];
    for (final t in terms) {
      final d = await _termDir(subject, t);
      await for (final e in d.list()) {
        if (e is File) {
          out.add(VaultFile(
            file: e,
            subject: subject,
            term: t,
            size: await e.length(),
          ));
        }
      }
    }
    out.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return out;
  }

  Future<int> countFiles(String subject) async {
    return (await listFiles(subject)).length;
  }

  Future<List<VaultFile>> search(List<String> subjects, String query) async {
    final q = query.toLowerCase();
    final out = <VaultFile>[];
    for (final s in subjects) {
      for (final f in await listFiles(s)) {
        if (f.name.toLowerCase().contains(q)) out.add(f);
      }
    }
    return out;
  }

  // ---------- Create ----------

  // "file.pdf" -> "file (1).pdf" if the name is already taken
  Future<String> _uniquePath(Directory dir, String fileName) async {
    final base = p.basenameWithoutExtension(fileName);
    final ext = p.extension(fileName);
    var candidate = p.join(dir.path, fileName);
    var i = 1;
    while (await File(candidate).exists()) {
      candidate = p.join(dir.path, '$base ($i)$ext');
      i++;
    }
    return candidate;
  }

  /// Copies a picked file into Files/`<subject>`/`<term>`/
  Future<VaultFile> addFile(String subject, String term, File source) async {
    final dir = await _termDir(subject, term);
    final dest = await _uniquePath(dir, _safe(p.basename(source.path)));
    final copied = await source.copy(dest);
    return VaultFile(
      file: copied,
      subject: subject,
      term: term,
      size: await copied.length(),
    );
  }

  // ---------- Update ----------

  Future<File> _moveFile(File src, String dest) async {
    try {
      return await src.rename(dest);
    } on FileSystemException {
      final copied = await src.copy(dest);
      await src.delete();
      return copied;
    }
  }

  /// Renames a file. If the new name has no extension, the old one is kept.
  Future<VaultFile> rename(VaultFile vf, String newName) async {
    var name = _safe(newName);
    if (p.extension(name).isEmpty) name += p.extension(vf.name);
    if (name == vf.name) return vf;

    final dest = await _uniquePath(vf.file.parent, name);
    final moved = await _moveFile(vf.file, dest);
    return VaultFile(
        file: moved, subject: vf.subject, term: vf.term, size: vf.size);
  }

  Future<VaultFile> moveTo(VaultFile vf, String subject, String term) async {
    final dir = await _termDir(subject, term);
    final dest = await _uniquePath(dir, vf.name);
    final moved = await _moveFile(vf.file, dest);
    return VaultFile(file: moved, subject: subject, term: term, size: vf.size);
  }

  Future<void> archive(VaultFile vf) async {
    final r = await root();
    final d = Directory(
        p.join(r.path, 'Archive', _safe(vf.subject), _safe(vf.term)));
    await d.create(recursive: true);
    await _moveFile(vf.file, await _uniquePath(d, vf.name));
  }

  /// When a subject is renamed, its folder (and files) follow the new name.
  Future<void> renameSubject(String oldName, String newName) async {
    if (_safe(oldName) == _safe(newName)) return;
    final r = await root();
    final from = Directory(p.join(r.path, 'Files', _safe(oldName)));
    final to = Directory(p.join(r.path, 'Files', _safe(newName)));
    if (!await from.exists() || await to.exists()) return;
    await from.rename(to.path);
  }

  // ---------- Delete ----------

  Future<void> delete(VaultFile vf) async {
    if (await vf.file.exists()) await vf.file.delete();
  }

  // ---------- AI Summaries ----------

  Future<Directory> _summariesDir(String subject) async {
    final r = await root();
    final d = Directory(p.join(r.path, 'Summaries', _safe(subject)));
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  /// Saves an AI summary to cache
  Future<void> saveSummary(String subject, String fileName, Map<String, dynamic> summaryJson) async {
    final dir = await _summariesDir(subject);
    final summaryFile = File(p.join(dir.path, '$fileName.summary.json'));
    await summaryFile.writeAsString(const JsonEncoder.withIndent('  ').convert(summaryJson));
  }

  /// Loads a cached AI summary, returns null if not found
  Future<Map<String, dynamic>?> loadSummary(String subject, String fileName) async {
    try {
      final dir = await _summariesDir(subject);
      final summaryFile = File(p.join(dir.path, '$fileName.summary.json'));
      if (!await summaryFile.exists()) return null;
      final decoded = jsonDecode(await summaryFile.readAsString());
      return Map<String, dynamic>.from(decoded as Map);
    } catch (_) {
      return null;
    }
  }

  /// Deletes a cached summary
  Future<void> deleteSummary(String subject, String fileName) async {
    try {
      final dir = await _summariesDir(subject);
      final summaryFile = File(p.join(dir.path, '$fileName.summary.json'));
      if (await summaryFile.exists()) await summaryFile.delete();
    } catch (_) {
      // Ignore errors
    }
  }

  // ---------- AI Quizzes ----------

  Future<Directory> _quizzesDir(String subject) async {
    final r = await root();
    final d = Directory(p.join(r.path, 'Quizzes', _safe(subject)));
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  /// Saves a quiz to cache
  Future<void> saveQuiz(String subject, String fileName, Map<String, dynamic> quizJson) async {
    final dir = await _quizzesDir(subject);
    final quizFile = File(p.join(dir.path, '$fileName.quiz.json'));
    await quizFile.writeAsString(const JsonEncoder.withIndent('  ').convert(quizJson));
  }

  /// Loads a cached quiz, returns null if not found
  Future<Map<String, dynamic>?> loadQuiz(String subject, String fileName) async {
    try {
      final dir = await _quizzesDir(subject);
      final quizFile = File(p.join(dir.path, '$fileName.quiz.json'));
      if (!await quizFile.exists()) return null;
      final decoded = jsonDecode(await quizFile.readAsString());
      return Map<String, dynamic>.from(decoded as Map);
    } catch (_) {
      return null;
    }
  }

  /// Deletes a cached quiz
  Future<void> deleteQuiz(String subject, String fileName) async {
    try {
      final dir = await _quizzesDir(subject);
      final quizFile = File(p.join(dir.path, '$fileName.quiz.json'));
      if (await quizFile.exists()) await quizFile.delete();
    } catch (_) {
      // Ignore errors
    }
  }
}