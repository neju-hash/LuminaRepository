import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;

import 'ai_summary_screen.dart';
import 'app_drawer.dart';
import 'app_state.dart';
import 'models/ai_summary.dart';
import 'models/quiz_session.dart';
import 'models/quiz_question.dart';
import 'nav_bar.dart';
import 'quiz_screen.dart';
import 'services/ai_service.dart';
import 'services/text_extractor.dart';
import 'upload_handout_screen.dart';
import 'vault_storage.dart';

enum _FileAction { open, summarize, quiz, move, rename, delete }

class FileManagerScreen extends StatefulWidget {
  const FileManagerScreen({super.key});

  @override
  State<FileManagerScreen> createState() => _FileManagerScreenState();
}

class _FileManagerScreenState extends State<FileManagerScreen> {
  static const Color _bg = Color.fromARGB(255, 5, 7, 14);
  static const Color _dark = Color.fromARGB(255, 5, 14, 36);
  static const Color _light = Color.fromARGB(255, 197, 215, 255);
  static const Color _card = Color.fromARGB(255, 168, 196, 255);
  static const Color _red = Color.fromARGB(255, 235, 87, 60);

  final VaultStorage _vault = VaultStorage.instance;
  final TextEditingController _searchCtrl = TextEditingController();

  List<String> _subjects = [];
  Map<String, int> _counts = {};
  String? _selected;
  String _term = kTerms.first;
  List<VaultFile> _files = [];
  List<VaultFile> _results = [];
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ---------- Data ----------

  Future<void> _load() async {
    // One folder per confirmed subject, created automatically
    _subjects = AppState.instance.subjects;
    if (_selected == null || !_subjects.contains(_selected)) {
      _selected = _subjects.isEmpty ? null : _subjects.first;
    }
    await _vault.ensureSubjects(_subjects);
    await _reload();
  }

  Future<void> _reload() async {
    final counts = <String, int>{};
    for (final s in _subjects) {
      counts[s] = await _vault.countFiles(s);
    }
    final files = _selected == null
        ? <VaultFile>[]
        : await _vault.listFiles(_selected!, term: _term);
    final results =
        _query.isEmpty ? <VaultFile>[] : await _vault.search(_subjects, _query);

    if (!mounted) return;
    setState(() {
      _counts = counts;
      _files = files;
      _results = results;
      _loading = false;
    });
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // ---------- Actions (Create / Read / Update / Delete) ----------

  // CREATE: pick files and copy them into the selected subject + term
  Future<void> _upload() async {
    // Navigate to upload handout screen instead of inline file picker
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const UploadHandoutScreen()),
    );
    // Reload after returning from upload screen
    await _reload();
  }

  // READ: open with an installed reader app
  Future<void> _open(VaultFile vf) async {
    final result = await OpenFilex.open(vf.file.path);
    if (result.type != ResultType.done) {
      _snack('No app found to open this file.');
    }
  }

  // UPDATE: rename
  Future<void> _rename(VaultFile vf) async {
    final ctrl =
        TextEditingController(text: p.basenameWithoutExtension(vf.name));
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _dark,
        title: const Text('Rename file',
            style: TextStyle(color: _light, fontFamily: 'DMSans')),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white, fontFamily: 'DMSans'),
          decoration: const InputDecoration(
            enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.grey)),
            focusedBorder:
                UnderlineInputBorder(borderSide: BorderSide(color: _light)),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: const Text('Save')),
        ],
      ),
    );

    if (newName == null || newName.isEmpty) return;
    await _vault.rename(vf, newName);
    await _reload();
  }

  // UPDATE: move to another subject/term, or archive
  Future<void> _moveOrArchive(VaultFile vf) async {
    var subject = vf.subject;
    var term = vf.term;

    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: _dark,
          title: const Text('Move or archive',
              style: TextStyle(color: _light, fontFamily: 'DMSans')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dropdown('Subject', subject, _subjects,
                  (v) => setLocal(() => subject = v ?? subject)),
              const SizedBox(height: 12),
              _dropdown('Term', term, kTerms,
                  (v) => setLocal(() => term = v ?? term)),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            TextButton(
                onPressed: () => Navigator.pop(ctx, 'archive'),
                child: const Text('Archive', style: TextStyle(color: _red))),
            TextButton(
                onPressed: () => Navigator.pop(ctx, 'move'),
                child: const Text('Move')),
          ],
        ),
      ),
    );

    if (action == 'move') {
      await _vault.moveTo(vf, subject, term);
      _snack('Moved to $subject · $term');
    } else if (action == 'archive') {
      await _vault.archive(vf);
      _snack('Archived');
    } else {
      return;
    }
    await _reload();
  }

  // DELETE
  Future<void> _delete(VaultFile vf) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _dark,
        title: const Text('Delete file?',
            style: TextStyle(color: _light, fontFamily: 'DMSans')),
        content: Text('"${vf.name}" will be deleted permanently.',
            style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete', style: TextStyle(color: _red))),
        ],
      ),
    );
    if (ok != true) return;
    await _vault.delete(vf);
    await _reload();
  }

  // AI SUMMARIZE: extract text and generate summary
  Future<void> _summarizeWithAI(VaultFile vf) async {
    // Check if file is PDF or DOCX
    final extension = vf.name.toLowerCase().split('.').last;
    if (extension != 'pdf' && extension != 'docx') {
      _snack('AI summarization only supports PDF and DOCX files');
      return;
    }

    // Check for cached summary first
    final cachedSummary = await _vault.loadSummary(vf.subject, vf.name);
    if (cachedSummary != null) {
      final summary = AiSummary.fromJson(cachedSummary);
      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AiSummaryScreen(
              summary: summary,
              onRegenerate: () async {
                Navigator.pop(context);
                await _vault.deleteSummary(vf.subject, vf.name);
                await _summarizeWithAI(vf);
              },
              onSaveToNotes: () {
                _snack('Saved to notes');
                Navigator.pop(context);
              },
            ),
          ),
        );
      }
      return;
    }

    // Show loading dialog
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: _dark,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: _light),
              const SizedBox(height: 20),
              const Text(
                'Extracting text from document...',
                style: TextStyle(
                  color: _light,
                  fontFamily: 'DMSans',
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );

    try {
      // Step 1: Extract text
      final extractor = TextExtractor();
      final text = await extractor.extractText(vf.file);

      // Update dialog
      if (mounted) {
        Navigator.pop(context);
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => PopScope(
            canPop: false,
            child: AlertDialog(
              backgroundColor: _dark,
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: _light),
                  const SizedBox(height: 20),
                  const Text(
                    'Generating AI summary...\nThis may take a moment.',
                    style: TextStyle(
                      color: _light,
                      fontFamily: 'DMSans',
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );
      }

      // Step 2: Generate summary
      final aiService = AiService();
      final apiResponse = await aiService.generateSummary(text, vf.subject);
      final summary = AiSummary.fromApiResponse(apiResponse, vf.name);

      // Cache the summary
      await _vault.saveSummary(vf.subject, vf.name, summary.toJson());

      // Close loading dialog
      if (mounted) {
        Navigator.pop(context);

        // Navigate to summary screen
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AiSummaryScreen(
              summary: summary,
              onRegenerate: () async {
                Navigator.pop(context);
                await _vault.deleteSummary(vf.subject, vf.name);
                await _summarizeWithAI(vf);
              },
              onSaveToNotes: () {
                _snack('Saved to notes');
                Navigator.pop(context);
              },
            ),
          ),
        );
      }
    } catch (e) {
      // Close loading dialog
      if (mounted) {
        Navigator.pop(context);

        // Show error dialog
        String errorMessage = 'Failed to generate summary';
        if (e.toString().contains('API key')) {
          errorMessage = 'API key not configured or invalid.\nPlease set your API key in settings.';
        } else if (e.toString().contains('Network error')) {
          errorMessage = 'Network error. Please check your internet connection.';
        } else if (e.toString().contains('No text could be extracted')) {
          errorMessage = 'Could not extract text from this file.\nThe file may be image-based or corrupted.';
        } else if (e.toString().contains('File too large')) {
          errorMessage = 'File is too large to process.';
        } else {
          errorMessage = 'Failed to generate summary:\n${e.toString()}';
        }

        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: _dark,
            title: const Text(
              'Error',
              style: TextStyle(color: _light, fontFamily: 'DMSans'),
            ),
            content: Text(
              errorMessage,
              style: const TextStyle(color: Colors.white70, fontFamily: 'DMSans'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    }
  }

  // AI QUIZ GENERATION: extract text and generate quiz
  Future<void> _generateQuizWithAI(VaultFile vf) async {
    // Check if file is PDF or DOCX
    final extension = vf.name.toLowerCase().split('.').last;
    if (extension != 'pdf' && extension != 'docx') {
      _snack('Quiz generation only supports PDF and DOCX files');
      return;
    }

    // Check for cached quiz first
    final cachedQuiz = await _vault.loadQuiz(vf.subject, vf.name);
    if (cachedQuiz != null) {
      // Show dialog to use cached or generate new
      if (!mounted) return;
      final useCache = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: _dark,
          title: const Text(
            'Quiz Available',
            style: TextStyle(color: _light, fontFamily: 'DMSans'),
          ),
          content: const Text(
            'A quiz for this file already exists. Would you like to use it or generate a new one?',
            style: TextStyle(color: Colors.white70, fontFamily: 'DMSans'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Generate New'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Use Cached'),
            ),
          ],
        ),
      );

      if (useCache == null) return;

      if (useCache) {
        // Load cached quiz and navigate
        try {
          final session = QuizSession.fromJson(cachedQuiz);
          if (mounted) {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => QuizScreen(session: session),
              ),
            );
          }
          return;
        } catch (e) {
          // If cached quiz is invalid, generate new one
          await _vault.deleteQuiz(vf.subject, vf.name);
        }
      } else {
        // Delete cached quiz to generate new one
        await _vault.deleteQuiz(vf.subject, vf.name);
      }
    }

    // Show loading dialog
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: _dark,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: _light),
              const SizedBox(height: 20),
              const Text(
                'Extracting text from document...',
                style: TextStyle(
                  color: _light,
                  fontFamily: 'DMSans',
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );

    try {
      // Step 1: Extract text
      final extractor = TextExtractor();
      final text = await extractor.extractText(vf.file);

      // Check if text is too short
      final wordCount = text.split(RegExp(r'\s+')).length;
      int questionCount = 10;
      if (wordCount < 100) {
        throw Exception('File too short for quiz generation.\nPlease upload a longer document.');
      } else if (wordCount < 300) {
        questionCount = 5;
      } else if (wordCount < 500) {
        questionCount = 7;
      }

      // Update dialog
      if (mounted) {
        Navigator.pop(context);
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => PopScope(
            canPop: false,
            child: AlertDialog(
              backgroundColor: _dark,
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: _light),
                  const SizedBox(height: 20),
                  Text(
                    'Generating $questionCount quiz questions...\nThis may take a moment.',
                    style: const TextStyle(
                      color: _light,
                      fontFamily: 'DMSans',
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );
      }

      // Step 2: Generate quiz
      final aiService = AiService();
      final apiResponse = await aiService.generateQuiz(text, vf.subject, questionCount);

      // Parse questions
      final questionsList = (apiResponse['questions'] as List)
          .map((q) => QuizQuestion.fromJson(Map<String, dynamic>.from(q as Map)))
          .toList();

      // Create quiz session
      final session = QuizSession(
        questions: questionsList,
        subjectName: vf.subject,
        sourceFileName: vf.name,
      );

      // Cache the quiz
      await _vault.saveQuiz(vf.subject, vf.name, session.toJson());

      // Close loading dialog
      if (mounted) {
        Navigator.pop(context);

        // Navigate to quiz screen
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => QuizScreen(session: session),
          ),
        );
      }
    } catch (e) {
      // Close loading dialog
      if (mounted) {
        Navigator.pop(context);

        // Show error dialog
        String errorMessage = 'Failed to generate quiz';
        if (e.toString().contains('API key')) {
          errorMessage = 'API key not configured or invalid.\nPlease set your API key in settings.';
        } else if (e.toString().contains('Network error')) {
          errorMessage = 'Network error. Please check your internet connection.';
        } else if (e.toString().contains('No text could be extracted')) {
          errorMessage = 'Could not extract text from this file.\nThe file may be image-based or corrupted.';
        } else if (e.toString().contains('File too short')) {
          errorMessage = e.toString().replaceAll('Exception: ', '');
        } else if (e.toString().contains('Invalid')) {
          errorMessage = 'AI generated invalid quiz format.\nPlease try again.';
        } else {
          errorMessage = 'Failed to generate quiz:\n${e.toString()}';
        }

        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: _dark,
            title: const Text(
              'Error',
              style: TextStyle(color: _light, fontFamily: 'DMSans'),
            ),
            content: Text(
              errorMessage,
              style: const TextStyle(color: Colors.white70, fontFamily: 'DMSans'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    }
  }

  Future<void> _onAction(_FileAction action, VaultFile vf) async {
    switch (action) {
      case _FileAction.open:
        await _open(vf);
        break;
      case _FileAction.summarize:
        await _summarizeWithAI(vf);
        break;
      case _FileAction.quiz:
        await _generateQuizWithAI(vf);
        break;
      case _FileAction.move:
        await _moveOrArchive(vf);
        break;
      case _FileAction.rename:
        await _rename(vf);
        break;
      case _FileAction.delete:
        await _delete(vf);
        break;
    }
  }

  // ---------- UI ----------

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
        drawer: const AppDrawer(),
        body: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: _light))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                  children: [
                    // Hamburger menu button
                    Row(
                      children: [
                        Builder(
                          builder: (ctx) => IconButton(
                            icon: const Icon(Icons.menu, color: _light),
                            onPressed: () => Scaffold.of(ctx).openDrawer(),
                          ),
                        ),
                        const Spacer(),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _buildSearch(),
                    const SizedBox(height: 20),
                    if (_subjects.isEmpty)
                      _emptyText(
                          'No subjects yet. Scan your RAF and confirm your schedule to create folders.')
                    else if (_query.isNotEmpty)
                      ..._buildResults()
                    else ...[
                      _buildFolderGrid(),
                      const SizedBox(height: 24),
                      ..._buildFilePanel(),
                    ],
                  ],
                ),
        ),
        bottomNavigationBar: LuminaNavBar(
          current: NavTab.fileManager,
          addLabel: 'Upload/Edit',
          onAdd: _upload,
        ),
      ),
    );
  }

  Widget _buildSearch() {
    return TextField(
      controller: _searchCtrl,
      onChanged: (v) {
        _query = v.trim();
        _reload();
      },
      style: const TextStyle(
          color: Colors.white, fontFamily: 'DMSans', fontSize: 14),
      decoration: InputDecoration(
        hintText: 'Search for file',
        hintStyle: const TextStyle(color: Colors.grey, fontFamily: 'DMSans'),
        prefixIcon: const Icon(Icons.search, color: _light),
        filled: true,
        fillColor: _dark,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: _light.withValues(alpha: 0.5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: const BorderSide(color: _light),
        ),
      ),
    );
  }

  Widget _buildFolderGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.45,
      children: [
        for (final s in _subjects) _folderCard(s),
      ],
    );
  }

  Widget _folderCard(String subject) {
    final selected = subject == _selected;
    final count = _counts[subject] ?? 0;
    return GestureDetector(
      onTap: () {
        setState(() => _selected = subject);
        _reload();
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? _card.withValues(alpha: 0.25)
              : _dark.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? _light : _light.withValues(alpha: 0.5),
            width: selected ? 2 : 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Icon(Icons.folder_outlined, color: _light, size: 22),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$count ${count == 1 ? 'file' : 'files'}',
                  style: const TextStyle(
                    color: _light,
                    fontFamily: 'DMSans',
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  subject,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _light,
                    fontFamily: 'DMSans',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildFilePanel() {
    return [
      Text(
        _selected ?? '',
        style: const TextStyle(
          color: _light,
          fontFamily: 'DMSans',
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 12),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final t in kTerms) ...[
              _termChip(t),
              const SizedBox(width: 8),
            ],
          ],
        ),
      ),
      const SizedBox(height: 8),
      if (_files.isEmpty)
        _emptyText('No files in $_term yet. Tap + to upload.')
      else
        for (final f in _files) _fileTile(f),
    ];
  }

  Widget _termChip(String term) {
    final selected = term == _term;
    return GestureDetector(
      onTap: () {
        setState(() => _term = term);
        _reload();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? _card : _dark,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _light.withValues(alpha: 0.5)),
        ),
        child: Text(
          term,
          style: TextStyle(
            color: selected ? _dark : _light,
            fontFamily: 'DMSans',
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  List<Widget> _buildResults() {
    if (_results.isEmpty) return [_emptyText('No files match "$_query".')];
    return [
      for (final f in _results) _fileTile(f, showPath: true),
    ];
  }

  Widget _fileTile(VaultFile vf, {bool showPath = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _open(vf),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vf.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontFamily: 'DMSans',
                        fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    showPath
                        ? '${vf.subject} · ${vf.term} · ${vf.sizeLabel}'
                        : vf.sizeLabel,
                    style: const TextStyle(
                        color: Colors.grey,
                        fontFamily: 'DMSans',
                        fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          PopupMenuButton<_FileAction>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            color: _dark,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            onSelected: (a) => _onAction(a, vf),
            itemBuilder: (context) => [
              _menuItem(_FileAction.open, Icons.chrome_reader_mode_outlined,
                  'Open in reader'),
              _menuItem(_FileAction.summarize, Icons.auto_awesome_outlined,
                  'Summarize with AI'),
              _menuItem(
                  _FileAction.quiz, Icons.quiz_outlined, 'Generate quiz'),
              _menuItem(_FileAction.rename, Icons.edit_outlined, 'Rename'),
              _menuItem(_FileAction.move, Icons.drive_file_move_outline,
                  'Move or archive',
                  color: _red),
              _menuItem(_FileAction.delete, Icons.delete_outline, 'Delete',
                  color: _red),
            ],
          ),
        ],
      ),
    );
  }

  PopupMenuItem<_FileAction> _menuItem(
      _FileAction value, IconData icon, String label,
      {Color color = _light}) {
    return PopupMenuItem<_FileAction>(
      value: value,
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Text(label,
              style: TextStyle(
                  color: color, fontFamily: 'DMSans', fontSize: 13)),
        ],
      ),
    );
  }

  Widget _dropdown(String label, String value, List<String> items,
      ValueChanged<String?> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(label,
              style: const TextStyle(
                  color: Colors.grey, fontFamily: 'DMSans', fontSize: 12)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _light.withValues(alpha: 0.3)),
          ),
          child: DropdownButton<String>(
            value: value,
            isExpanded: true,
            underline: const SizedBox(),
            dropdownColor: _dark,
            icon: const Icon(Icons.arrow_drop_down, color: _light),
            style: const TextStyle(
                color: Colors.white, fontFamily: 'DMSans', fontSize: 14),
            items: [
              for (final i in items)
                DropdownMenuItem(
                    value: i, child: Text(i, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _emptyText(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(text,
          style: const TextStyle(
              color: Colors.grey, fontFamily: 'DMSans', fontSize: 13)),
    );
  }
}