import 'package:flutter/material.dart';

import 'app_state.dart';
import 'models/subject_schedule.dart';
import 'vault_storage.dart';

/// Opens the add / edit sheet.
/// Pass [existing] to edit (and delete) a class, leave it out to add a new one.
Future<void> showScheduleEditor(BuildContext context,
    {SubjectSchedule? existing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color.fromARGB(255, 5, 14, 36),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _ScheduleEditorSheet(existing: existing),
  );
}

class _ScheduleEditorSheet extends StatefulWidget {
  final SubjectSchedule? existing;
  const _ScheduleEditorSheet({this.existing});

  @override
  State<_ScheduleEditorSheet> createState() => _ScheduleEditorSheetState();
}

class _ScheduleEditorSheetState extends State<_ScheduleEditorSheet> {
  static const Color _dark = Color.fromARGB(255, 5, 14, 36);
  static const Color _light = Color.fromARGB(255, 197, 215, 255);
  static const Color _red = Color.fromARGB(255, 235, 87, 60);

  static const List<String> _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
  ];
  static const List<String> _types = ['Lecture', 'Lab', 'Both'];

  // 6:00 AM to 10:00 PM, every 30 minutes (same as the schedule screen)
  final List<TimeOfDay> _times = [
    for (int m = 6 * 60; m <= 22 * 60; m += 30)
      TimeOfDay(hour: m ~/ 60, minute: m % 60),
  ];

  late final TextEditingController _name;
  late final TextEditingController _room;
  late final TextEditingController _instructor;
  String? _day;
  String _type = 'Lecture';
  TimeOfDay? _start;
  TimeOfDay? _end;
  String? _error;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.subjectName ?? '');
    _room = TextEditingController(text: e?.room ?? '');
    _instructor = TextEditingController(text: e?.instructor ?? '');
    _day = e?.days;
    _type = e?.scheduleType ?? 'Lecture';
    _start = e?.startTime;
    _end = e?.endTime;
  }

  @override
  void dispose() {
    _name.dispose();
    _room.dispose();
    _instructor.dispose();
    super.dispose();
  }

  String _timeText(TimeOfDay t) =>
      SubjectSchedule(subjectName: '').formatTime(t);

  // ---------- Save (create / update) ----------

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter a course name.');
      return;
    }
    if (_day == null) {
      setState(() => _error = 'Pick a day.');
      return;
    }
    if (_start == null || _end == null) {
      setState(() => _error = 'Set the start and end time.');
      return;
    }
    final startMin = _start!.hour * 60 + _start!.minute;
    final endMin = _end!.hour * 60 + _end!.minute;
    if (endMin <= startMin) {
      setState(() => _error = 'End time must be after the start time.');
      return;
    }

    final app = AppState.instance;
    final existing = widget.existing;

    if (existing == null) {
      app.schedules.add(SubjectSchedule(
        subjectName: name,
        days: _day,
        startTime: _start,
        endTime: _end,
        scheduleType: _type,
        room: _room.text.trim(),
        instructor: _instructor.text.trim(),
      ));
    } else {
      final oldName = existing.subjectName;
      if (oldName != name) {
        // The subject's handout folder follows the new name, and so do the
        // other cards of the same subject (e.g. its lab card)
        await VaultStorage.instance.renameSubject(oldName, name);
        for (final s in app.schedules) {
          if (s.subjectName == oldName) s.subjectName = name;
        }
      }
      existing
        ..days = _day
        ..startTime = _start
        ..endTime = _end
        ..scheduleType = _type
        ..room = _room.text.trim()
        ..instructor = _instructor.text.trim();
    }

    await app.save();
    if (mounted) Navigator.pop(context);
  }

  // ---------- Delete ----------

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _dark,
        title: const Text('Delete this class?',
            style: TextStyle(color: _light, fontFamily: 'DMSans')),
        content: const Text(
            'Only this card is removed. The subject\'s handouts stay in the File Manager.',
            style: TextStyle(color: Colors.white70)),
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

    AppState.instance.schedules.remove(widget.existing);
    await AppState.instance.save();
    if (mounted) Navigator.pop(context);
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isEdit ? 'Edit class' : 'Add class',
                style: const TextStyle(
                  color: _light,
                  fontFamily: 'DMSans',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              _textField('Course name', _name,
                  capitalization: TextCapitalization.words),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _dropdown<String>(
                      label: 'Day',
                      value: _days.contains(_day) ? _day : null,
                      hint: 'Select day',
                      items: _days,
                      text: (v) => v,
                      onChanged: (v) => setState(() => _day = v),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _dropdown<String>(
                      label: 'Type',
                      value: _type,
                      items: _types,
                      text: (v) => v,
                      onChanged: (v) => setState(() => _type = v ?? _type),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _dropdown<TimeOfDay>(
                      label: 'Start time',
                      value: _times.contains(_start) ? _start : null,
                      hint: '--:--',
                      items: _times,
                      text: _timeText,
                      onChanged: (v) => setState(() => _start = v),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _dropdown<TimeOfDay>(
                      label: 'End time',
                      value: _times.contains(_end) ? _end : null,
                      hint: '--:--',
                      items: _times,
                      text: _timeText,
                      onChanged: (v) => setState(() => _end = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _textField('Room', _room)),
                  const SizedBox(width: 12),
                  Expanded(child: _textField('Instructor', _instructor)),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!,
                    style: const TextStyle(
                        color: _red, fontFamily: 'DMSans', fontSize: 13)),
              ],
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 54),
                  backgroundColor: const Color.fromARGB(255, 168, 196, 255),
                  foregroundColor: _dark,
                  elevation: 0,
                  textStyle: const TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 16,
                      fontWeight: FontWeight.bold),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                ),
                child: Text(_isEdit ? 'Save changes' : 'Add class'),
              ),
              if (_isEdit) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _delete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete class'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    foregroundColor: _red,
                    side: const BorderSide(color: _red),
                    textStyle: const TextStyle(
                        fontFamily: 'DMSans', fontWeight: FontWeight.bold),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 6),
      child: Text(text,
          style: const TextStyle(
              color: Colors.grey, fontFamily: 'DMSans', fontSize: 12)),
    );
  }

  Widget _textField(String label, TextEditingController controller,
      {TextCapitalization capitalization = TextCapitalization.sentences}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        TextField(
          controller: controller,
          textCapitalization: capitalization,
          style: const TextStyle(
              color: Colors.white, fontFamily: 'DMSans', fontSize: 15),
          decoration: InputDecoration(
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:
                  BorderSide(color: _light.withValues(alpha: 0.3), width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _light, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _dropdown<T>({
    required String label,
    required T? value,
    required List<T> items,
    required String Function(T) text,
    required ValueChanged<T?> onChanged,
    String hint = '',
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _light.withValues(alpha: 0.3), width: 1.5),
          ),
          child: DropdownButton<T>(
            value: value,
            isExpanded: true,
            underline: const SizedBox(),
            dropdownColor: _dark,
            menuMaxHeight: 320,
            hint: Text(hint,
                style: const TextStyle(
                    color: Colors.white, fontFamily: 'DMSans', fontSize: 14)),
            icon: const Icon(Icons.arrow_drop_down, color: _light),
            style: const TextStyle(
                color: Colors.white, fontFamily: 'DMSans', fontSize: 14),
            items: [
              for (final i in items)
                DropdownMenuItem<T>(
                  value: i,
                  child: Text(text(i), overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}