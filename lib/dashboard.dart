import 'dart:async';

import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';

import 'app_drawer.dart';
import 'app_state.dart';
import 'models/subject_schedule.dart';
import 'nav_bar.dart';
import 'scan.dart';
import 'schedule_editor.dart';
import 'upload_handout_screen.dart';
import 'vault_storage.dart';

// What the dashboard shows right now
class _Agenda {
  final SubjectSchedule? upNext;
  final int upNextOffset; // 0 = today, 1 = tomorrow, 2+ = later this week
  final List<SubjectSchedule> today;
  final List<SubjectSchedule> tomorrow;

  const _Agenda({
    required this.upNext,
    required this.upNextOffset,
    required this.today,
    required this.tomorrow,
  });
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const Color _bg = Color.fromARGB(255, 5, 7, 14);
  static const Color _dark = Color.fromARGB(255, 5, 14, 36);
  static const Color _light = Color.fromARGB(255, 197, 215, 255);
  static const Color _card = Color.fromARGB(255, 168, 196, 255);
  static const Color _badge = Color.fromARGB(255, 235, 87, 60);

  final AppState _app = AppState.instance;
  final VaultStorage _vault = VaultStorage.instance;

  Timer? _ticker;
  DateTime _now = DateTime.now();

  // Handout files of each subject (from the File Manager folders)
  Map<String, List<VaultFile>> _handouts = {};

  // Cards whose handout list is open
  final Set<SubjectSchedule> _expanded = {};

  @override
  void initState() {
    super.initState();
    _app.addListener(_onAppChanged);
    // Refresh the clock so "In 25 min" and the lists stay correct
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    _loadHandouts();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _app.removeListener(_onAppChanged);
    super.dispose();
  }

  // Runs after any save (new class, edit, delete, new GWA, new semester)
  void _onAppChanged() {
    if (!mounted) return;
    setState(() => _now = DateTime.now());
    _loadHandouts();
  }

  Future<void> _loadHandouts() async {
    final map = <String, List<VaultFile>>{};
    for (final s in _app.subjects) {
      map[s] = await _vault.listFiles(s);
    }
    if (!mounted) return;
    setState(() => _handouts = map);
  }

  // ---------- Which class is next? ----------

  _Agenda _buildAgenda() {
    // Only cards that have a day and both times
    final all = _app.schedules
        .where((s) =>
            s.dayNumber != null && s.startMinutes != null && s.endMinutes != null)
        .toList();

    List<SubjectSchedule> forDay(int day) => all
        .where((s) => s.dayNumber == day)
        .toList()
      ..sort((a, b) => a.startMinutes!.compareTo(b.startMinutes!));

    final nowMin = _now.hour * 60 + _now.minute;
    final todayNum = _now.weekday; // 1 = Monday ... 7 = Sunday

    // Today's classes that are not finished yet
    final todayLeft =
        forDay(todayNum).where((s) => s.endMinutes! > nowMin).toList();

    SubjectSchedule? upNext;
    var offset = 0;
    if (todayLeft.isNotEmpty) {
      upNext = todayLeft.first;
    } else {
      // Nothing left today: first class of the next day that has one
      for (var o = 1; o <= 7; o++) {
        final day = (todayNum - 1 + o) % 7 + 1;
        final list = forDay(day);
        if (list.isNotEmpty) {
          upNext = list.first;
          offset = o;
          break;
        }
      }
    }

    final today = offset == 0 && upNext != null
        ? todayLeft.where((s) => s != upNext).toList()
        : todayLeft;

    return _Agenda(
      upNext: upNext,
      upNextOffset: offset,
      today: today,
      tomorrow: forDay(todayNum % 7 + 1),
    );
  }

  String _badgeText(SubjectSchedule s, int offset) {
    if (offset == 1) return 'Tomorrow';
    if (offset == 7) return 'Next ${s.days}';
    if (offset > 1) return s.days ?? '';

    final nowMin = _now.hour * 60 + _now.minute;
    final start = s.startMinutes!;
    if (start <= nowMin) return 'Now';

    final diff = start - nowMin;
    if (diff < 60) return 'In $diff min';
    final h = diff ~/ 60;
    final m = diff % 60;
    return m == 0 ? 'In ${h}h' : 'In ${h}h ${m}m';
  }

  // ---------- Actions ----------

  void _editClass(SubjectSchedule s) => showScheduleEditor(context, existing: s);

  void _showAddMenu() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _dark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.document_scanner_outlined, color: _light),
              title: const Text('Scan RAF',
                  style: TextStyle(color: _light, fontFamily: 'DMSans')),
              subtitle: const Text('Replaces your current schedule',
                  style: TextStyle(color: Colors.grey, fontSize: 12)),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ScanScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_calendar_outlined, color: _light),
              title: const Text('Add class manually',
                  style: TextStyle(color: _light, fontFamily: 'DMSans')),
              onTap: () {
                Navigator.pop(ctx);
                showScheduleEditor(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.upload_file_outlined, color: _light),
              title: const Text('Upload handout',
                  style: TextStyle(color: _light, fontFamily: 'DMSans')),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const UploadHandoutScreen()),
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _openFile(VaultFile f) async {
    final result = await OpenFilex.open(f.file.path);
    if (result.type != ResultType.done && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No app found to open this file.')),
      );
    }
  }

  String _defaultYear() {
    final y = _now.year;
    return _now.month >= 6 ? '$y-${y + 1}' : '${y - 1}-$y';
  }

  // Add / change the semester shown in the chip
  Future<void> _editSemester() async {
    const options = ['1st Sem', '2nd Sem', 'Summer'];
    var sem = options.first;
    var year = _defaultYear();

    final current = _app.semester;
    if (current != null) {
      for (final o in options) {
        if (current.startsWith(o)) {
          sem = o;
          final rest = current.substring(o.length).trim();
          if (rest.isNotEmpty) year = rest;
        }
      }
    }
    final yearCtrl = TextEditingController(text: year);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: _dark,
          title: const Text('Semester',
              style: TextStyle(color: _light, fontFamily: 'DMSans')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<String>(
                value: sem,
                isExpanded: true,
                dropdownColor: _dark,
                style: const TextStyle(color: Colors.white, fontFamily: 'DMSans'),
                items: [
                  for (final o in options)
                    DropdownMenuItem(value: o, child: Text(o)),
                ],
                onChanged: (v) => setLocal(() => sem = v ?? sem),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: yearCtrl,
                style: const TextStyle(color: Colors.white, fontFamily: 'DMSans'),
                decoration: const InputDecoration(
                  labelText: 'School year',
                  labelStyle: TextStyle(color: Colors.grey),
                  hintText: '2026-2027',
                  hintStyle: TextStyle(color: Colors.grey),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Save')),
          ],
        ),
      ),
    );

    if (saved != true) return;
    _app.semester = '$sem ${yearCtrl.text.trim()}'.trim();
    await _app.save();
  }

  // ---------- Screen ----------

  @override
  Widget build(BuildContext context) {
    final agenda = _buildAgenda();
    final hasAny = _app.schedules.isNotEmpty;
    final name = _app.userName.isEmpty ? 'user' : _app.userName;
    final gwa = _app.gwa;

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
          child: ListView(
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
              Text(
                "Welcome, $name!",
                style: const TextStyle(
                  color: _light,
                  fontFamily: 'DMSans',
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              // Semester + GWA chips (tap the semester to change it)
              Row(
                children: [
                  GestureDetector(
                    onTap: _editSemester,
                    child: _chip(_app.semester ?? 'Add Sem'),
                  ),
                  const SizedBox(width: 12),
                  _chip('Current GWA: ${gwa == null ? '--' : gwa.toStringAsFixed(2)}'),
                ],
              ),
              const SizedBox(height: 20),

              _buildUpNext(agenda, hasAny),
              const SizedBox(height: 24),

              _sectionTitle("Today's timeline"),
              const SizedBox(height: 12),
              ..._buildTimeline(
                agenda.today,
                hasAny ? 'No more classes today' : 'No values yet...',
              ),
              const SizedBox(height: 12),

              _sectionTitle("Tomorrow's timeline"),
              const SizedBox(height: 12),
              ..._buildTimeline(
                agenda.tomorrow,
                hasAny ? 'No classes tomorrow' : 'No values yet...',
              ),
            ],
          ),
        ),
        bottomNavigationBar: LuminaNavBar(
          current: NavTab.dashboard,
          addLabel: 'Upload/Edit',
          onAdd: _showAddMenu,
        ),
      ),
    );
  }

  // ---------- Pieces ----------

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: _dark,
          fontFamily: 'DMSans',
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: _light,
        fontFamily: 'DMSans',
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _emptyCard(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color.fromARGB(255, 60, 75, 110),
          fontFamily: 'DMSans',
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildUpNext(_Agenda agenda, bool hasAny) {
    final item = agenda.upNext;
    if (item == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Up next",
            style: TextStyle(
              color: _light,
              fontFamily: 'DMSans',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          _emptyCard(hasAny ? 'No upcoming classes' : 'No values yet...'),
        ],
      );
    }

    // "Thursday · 10:00 AM - 1:00 PM · Lab 504"
    final dayPrefix = agenda.upNextOffset >= 2 ? '${item.days} · ' : '';
    final roomPart = item.room.isEmpty ? '' : ' · ${item.room}';

    return GestureDetector(
      onTap: () => _editClass(item),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Up next",
                  style: TextStyle(
                    color: _badge,
                    fontFamily: 'DMSans',
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: _badge,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _badgeText(item, agenda.upNextOffset),
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'DMSans',
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              item.subjectName,
              style: const TextStyle(
                color: _dark,
                fontFamily: 'DMSans',
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '$dayPrefix${item.timeRange}$roomPart',
              style: const TextStyle(
                  color: _dark, fontFamily: 'DMSans', fontSize: 14),
            ),
            if (item.instructor.isNotEmpty)
              Text(
                'Instructor: ${item.instructor}',
                style: const TextStyle(
                    color: _dark, fontFamily: 'DMSans', fontSize: 14),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildTimeline(List<SubjectSchedule> items, String emptyText) {
    if (items.isEmpty) return [_emptyCard(emptyText)];

    return [
      for (final item in items) ...[
        _timelineCard(item),
        const SizedBox(height: 12),
      ],
    ];
  }

  Widget _timelineCard(SubjectSchedule item) {
    final files = _handouts[item.subjectName] ?? const <VaultFile>[];
    final expanded = _expanded.contains(item);

    final details = [item.room, item.instructor].where((t) => t.isNotEmpty).join(' · ');

    return GestureDetector(
      onTap: () => _editClass(item),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    item.subjectName,
                    style: const TextStyle(
                      color: _dark,
                      fontFamily: 'DMSans',
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  item.formatTime(item.startTime!),
                  style: const TextStyle(
                    color: _dark,
                    fontFamily: 'DMSans',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            if (details.isNotEmpty)
              Text(
                details,
                style: const TextStyle(
                    color: _dark, fontFamily: 'DMSans', fontSize: 13),
              ),
            const SizedBox(height: 8),

            // Handouts chip: tap to show the files of this subject
            GestureDetector(
              onTap: files.isEmpty
                  ? null
                  : () => setState(() {
                        if (!_expanded.remove(item)) _expanded.add(item);
                      }),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _dark,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.description_outlined,
                        color: _light, size: 14),
                    const SizedBox(width: 6),
                    Text(
                      files.isEmpty
                          ? 'No handouts yet'
                          : '${files.length} ${files.length == 1 ? 'handout' : 'handouts'} available',
                      style: const TextStyle(
                        color: _light,
                        fontFamily: 'DMSans',
                        fontSize: 11,
                      ),
                    ),
                    if (files.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Icon(
                        expanded
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        color: _light,
                        size: 16,
                      ),
                    ],
                  ],
                ),
              ),
            ),

            if (expanded)
              for (final f in files)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _openFile(f),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.insert_drive_file_outlined,
                            color: _dark, size: 16),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${f.name}  ·  ${f.term}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: _dark,
                                fontFamily: 'DMSans',
                                fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}