import 'package:flutter/material.dart';
import 'models/subject_schedule.dart';
import 'app_state.dart';
import 'dashboard.dart';

class ScheduleInputScreen extends StatefulWidget {
  // Expects a list of maps with name, days, and time properties
  final List<Map<String, String>> subjects;

  const ScheduleInputScreen({super.key, required this.subjects});

  @override
  State<ScheduleInputScreen> createState() => _ScheduleInputScreenState();
}

class _ScheduleInputScreenState extends State<ScheduleInputScreen> {
  List<SubjectSchedule> _schedules = [];
  // One text controller per card, so the course name can be edited
  List<TextEditingController> _nameControllers = [];

  // Only single weekdays are allowed
  final List<String> _dayOptions = [
    'Select Day', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'
  ];

  // STI classes start on the hour or half hour: 6:00 AM to 10:00 PM, every 30 minutes
  final List<TimeOfDay> _timeOptions = [
    for (int minutes = 6 * 60; minutes <= 22 * 60; minutes += 30)
      TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
  ];

  @override
  void initState() {
    super.initState();
    _initializeSchedules();
  }

  @override
  void dispose() {
    for (final c in _nameControllers) {
      c.dispose();
    }
    super.dispose();
  }

  // Editing a name also updates the other cards of the same subject
  // (for example the lecture and lab cards of one course)
  void _updateName(int index, String value) {
    final oldName = _schedules[index].subjectName;
    for (int i = 0; i < _schedules.length; i++) {
      if (i == index || _schedules[i].subjectName != oldName) continue;
      _schedules[i].subjectName = value;
      _nameControllers[i].text = value;
    }
    _schedules[index].subjectName = value;
  }

  void _initializeSchedules() {
    final List<SubjectSchedule> result = [];

    for (final subjectData in widget.subjects) {
      // 1. Grab cleanly separated values from Map
      String cleanName = subjectData['name'] ?? "Unknown Subject";
      String rawDays = subjectData['days'] ?? "";
      String rawTime = subjectData['time'] ?? "";

      // 2. Parse the time and snap it to the hour or half hour
      TimeOfDay? parsedStartTime;
      TimeOfDay? parsedEndTime;

      if (rawTime.isNotEmpty) {
        List<String> times = rawTime.split('-');
        if (times.length == 2) {
          parsedStartTime = _snapToHalfHour(_parseTimeOfDay(times[0]));
          parsedEndTime = _snapToHalfHour(_parseTimeOfDay(times[1]));
        }
      }

      // 3. One card per day (so "TF" becomes a Tuesday card and a Friday card)
      for (final day in _expandDays(rawDays)) {
        SubjectSchedule schedule = SubjectSchedule(
          subjectName: cleanName,
          days: day,
          room: subjectData['room'] ?? '',
        );

        schedule.startTime = parsedStartTime;
        schedule.endTime = parsedEndTime;

        if (parsedStartTime != null && parsedEndTime != null) {
          final suggested = schedule.suggestScheduleType();
          if (suggested != "Unknown") {
            schedule.scheduleType = suggested;
          }
        }
        // A LAB room on the RAF means this row is the lab part
        if (subjectData['type'] == 'Lab') schedule.scheduleType = 'Lab';

        result.add(schedule);
      }
    }

    _schedules = result;
    _nameControllers = result
        .map((s) => TextEditingController(text: s.subjectName))
        .toList();
  }

  // Turns scanned day codes into single weekdays.
  // "M" -> [Monday], "TF" -> [Tuesday, Friday], "TTh" -> [Tuesday, Thursday].
  // Saturday is not an option, so "S" becomes "Select Day" (null).
  List<String?> _expandDays(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return [null];

    // Already a full day name
    for (final option in _dayOptions) {
      if (option != 'Select Day' && option.toLowerCase() == text.toLowerCase()) {
        return [option];
      }
    }

    // Day codes like M, T, W, Th, F, S (any mix)
    if (!RegExp(r'^(Th|M|T|W|F|S)+$', caseSensitive: false).hasMatch(text)) {
      return [null];
    }

    final days = <String?>[];
    for (final m in RegExp(r'Th|M|T|W|F|S', caseSensitive: false).allMatches(text)) {
      final day = _dayFromCode(m.group(0)!.toUpperCase());
      if (!days.contains(day)) days.add(day);
    }
    return days.isEmpty ? [null] : days;
  }

  String? _dayFromCode(String code) {
    switch (code) {
      case 'M': return 'Monday';
      case 'T': return 'Tuesday';
      case 'W': return 'Wednesday';
      case 'TH': return 'Thursday';
      case 'F': return 'Friday';
      default: return null; // 'S' (Saturday) is not an option
    }
  }

  TimeOfDay? _parseTimeOfDay(String timeStr) {
    try {
      timeStr = timeStr.toUpperCase().replaceAll('O', '0').replaceAll(' ', '');
      final regex = RegExp(r'(\d{1,2}):(\d{2})([AP]M)');
      final match = regex.firstMatch(timeStr);
      if (match != null) {
        int hour = int.parse(match.group(1)!);
        int minute = int.parse(match.group(2)!);
        String period = match.group(3)!;

        if (period == 'PM' && hour != 12) {
          hour += 12;
        } else if (period == 'AM' && hour == 12) {
          hour = 0;
        }

        return TimeOfDay(hour: hour, minute: minute);
      }
    } catch (e) {
      return null;
    }
    return null;
  }

  // Classes only start on :00 or :30, so fix small OCR mistakes
  // (7:05 -> 7:00, 7:25 -> 7:30, 7:50 -> 8:00)
  TimeOfDay? _snapToHalfHour(TimeOfDay? time) {
    if (time == null) return null;
    int total = time.hour * 60 + time.minute;
    total = ((total / 30).round()) * 30;
    total = total % (24 * 60);
    return TimeOfDay(hour: total ~/ 60, minute: total % 60);
  }

  String _formatTime(TimeOfDay time) {
    return SubjectSchedule(subjectName: '').formatTime(time);
  }

  void _updateTime(int index, bool isStartTime, TimeOfDay? picked) {
    if (picked == null) return;
    setState(() {
      if (isStartTime) {
        _schedules[index].startTime = picked;
      } else {
        _schedules[index].endTime = picked;
      }

      final suggested = _schedules[index].suggestScheduleType();
      if (suggested != "Unknown") {
        _schedules[index].scheduleType = suggested;
      }
    });
  }

  void _updateScheduleType(int index, String? newType) {
    if (newType != null) {
      setState(() {
        _schedules[index].scheduleType = newType;
      });
    }
  }

  void _updateScheduleDay(int index, String? newDay) {
    if (newDay != null) {
      setState(() {
        _schedules[index].days = newDay == 'Select Day' ? null : newDay;
      });
    }
  }

  void _deleteSchedule(int index) {
    final controller = _nameControllers.removeAt(index);
    setState(() {
      _schedules.removeAt(index);
    });
    // Dispose after the card has left the screen
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
  }

  Future<void> _confirmSchedule() async {
    if (_schedules.any((s) => s.subjectName.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a course name for every schedule.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final hasSchedules = _schedules.any(
      (schedule) => schedule.startTime != null && schedule.endTime != null,
    );

    if (!hasSchedules || _schedules.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add and set schedule times for at least one subject.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Save only what was confirmed here: names as edited, and without the
    // cards that were deleted
    AppState.instance.schedules = List<SubjectSchedule>.from(_schedules);

    // Also save the subject list to Documents/Lumina/profile.json
    await AppState.instance.save();
    if (!mounted) return;

    // Go to the dashboard and clear the screens behind it
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const DashboardScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 5, 7, 14),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.grey),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Schedule Details',
          style: TextStyle(color: Color.fromARGB(255, 197, 215, 255), fontFamily: 'DMSans', fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            const Text("Set Class Schedules", style: TextStyle(color: Color.fromARGB(255, 197, 215, 255), fontFamily: 'DMSans', fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text("Review extracted schedules or add your own", style: TextStyle(color: Colors.grey, fontFamily: 'DMSans', fontSize: 14)),
            const SizedBox(height: 25),

            if (_schedules.isEmpty)
              const Center(child: Padding(padding: EdgeInsets.all(20.0), child: Text("No schedules added.", style: TextStyle(color: Colors.grey))))
            else
              ..._schedules.asMap().entries.map((entry) {
                int index = entry.key;
                SubjectSchedule schedule = entry.value;
                return Padding(
                  key: ObjectKey(_nameControllers[index]),
                  padding: const EdgeInsets.only(bottom: 20.0),
                  child: _buildScheduleCard(schedule, index),
                );
              }),

            const SizedBox(height: 10),
            Center(
              child: ElevatedButton(
                onPressed: _confirmSchedule,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(280, 70), backgroundColor: const Color.fromARGB(255, 5, 14, 36), foregroundColor: const Color.fromARGB(255, 197, 215, 255),
                  textStyle: const TextStyle(fontFamily: 'DMSans', fontSize: 22, fontWeight: FontWeight.bold), shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(15.0))),
                ),
                child: const Text('Confirm Schedule'),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildScheduleCard(SubjectSchedule schedule, int index) {
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(color: Colors.transparent, borderRadius: BorderRadius.circular(15), border: Border.all(color: const Color.fromARGB(76, 197, 215, 255), width: 1.5)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(schedule.getScheduleIcon(), color: schedule.getScheduleColor(), size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _nameControllers[index],
                  onChanged: (value) => _updateName(index, value),
                  minLines: 1,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.words,
                  cursorColor: const Color.fromARGB(255, 197, 215, 255),
                  style: const TextStyle(color: Color.fromARGB(255, 197, 215, 255), fontFamily: 'DMSans', fontSize: 16, fontWeight: FontWeight.w600),
                  decoration: const InputDecoration(
                    isDense: true,
                    hintText: 'Course name',
                    hintStyle: TextStyle(color: Colors.grey, fontFamily: 'DMSans', fontSize: 16),
                    suffixIcon: Icon(Icons.edit_outlined, size: 16, color: Colors.grey),
                    suffixIconConstraints: BoxConstraints(minWidth: 24, minHeight: 24),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Color.fromARGB(76, 197, 215, 255)),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Color.fromARGB(255, 197, 215, 255)),
                    ),
                  ),
                ),
              ),
              IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent), onPressed: () => _deleteSchedule(index), tooltip: 'Delete Schedule', padding: EdgeInsets.zero, constraints: const BoxConstraints()),
            ],
          ),
          const SizedBox(height: 15),

          _buildDayDropdown(schedule, index),
          const SizedBox(height: 15),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(padding: EdgeInsets.only(left: 8.0, bottom: 6.0), child: Text("Type", style: TextStyle(color: Colors.grey, fontFamily: 'DMSans', fontSize: 12))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12), decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color.fromARGB(76, 197, 215, 255), width: 1.5)),
                child: DropdownButton<String>(
                  value: schedule.scheduleType, isExpanded: true, underline: const SizedBox(), dropdownColor: const Color.fromARGB(255, 5, 14, 36),
                  style: const TextStyle(color: Colors.white, fontFamily: 'DMSans', fontSize: 16, fontWeight: FontWeight.bold),
                  icon: const Icon(Icons.arrow_drop_down, color: Color.fromARGB(255, 197, 215, 255)),
                  items: ['Lecture', 'Lab', 'Both'].map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Row(
                        children: [
                          Icon(
                            value == 'Lab' ? Icons.science_outlined : value == 'Lecture' ? Icons.menu_book_outlined : Icons.auto_awesome_outlined,
                            size: 18, color: value == 'Lab' ? const Color.fromARGB(255, 255, 152, 0) : value == 'Lecture' ? const Color.fromARGB(255, 33, 150, 243) : const Color.fromARGB(255, 156, 39, 176),
                          ),
                          const SizedBox(width: 8), Text(value),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) => _updateScheduleType(index, value),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),

          Row(
            children: [
              Expanded(child: _buildTimeDropdown("Start Time", schedule.startTime, (t) => _updateTime(index, true, t))),
              const SizedBox(width: 16),
              Expanded(child: _buildTimeDropdown("End Time", schedule.endTime, (t) => _updateTime(index, false, t))),
            ],
          ),

          if (schedule.getDurationMinutes() != null)
            Padding(
              padding: const EdgeInsets.only(top: 12.0),
              child: Row(
                children: [
                  const Icon(Icons.timer_outlined, color: Colors.grey, size: 16),
                  const SizedBox(width: 6),
                  Text('Duration: ${schedule.getDurationDisplay()}', style: const TextStyle(color: Colors.grey, fontFamily: 'DMSans', fontSize: 12, fontStyle: FontStyle.italic)),
                ],
              ),
            ),
          const SizedBox(height: 15),

          Row(
            children: [
              Expanded(child: _buildTextField("Room", schedule.room, (v) => schedule.room = v)),
              const SizedBox(width: 16),
              Expanded(child: _buildTextField("Instructor", schedule.instructor, (v) => schedule.instructor = v)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(String label, String initial, ValueChanged<String> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(left: 8.0, bottom: 6.0), child: Text(label, style: const TextStyle(color: Colors.grey, fontFamily: 'DMSans', fontSize: 12))),
        TextFormField(
          initialValue: initial,
          onChanged: onChanged,
          cursorColor: const Color.fromARGB(255, 197, 215, 255),
          style: const TextStyle(color: Colors.white, fontFamily: 'DMSans', fontSize: 15),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color.fromARGB(76, 197, 215, 255), width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color.fromARGB(255, 197, 215, 255), width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDayDropdown(SubjectSchedule schedule, int index) {
    String currentValue =
        _dayOptions.contains(schedule.days) ? schedule.days! : 'Select Day';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(padding: EdgeInsets.only(left: 8.0, bottom: 6.0), child: Text("Day", style: TextStyle(color: Colors.grey, fontFamily: 'DMSans', fontSize: 12))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12), decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color.fromARGB(76, 197, 215, 255), width: 1.5)),
          child: DropdownButton<String>(
            value: currentValue, isExpanded: true, underline: const SizedBox(), dropdownColor: const Color.fromARGB(255, 5, 14, 36),
            style: const TextStyle(color: Colors.white, fontFamily: 'DMSans', fontSize: 16, fontWeight: FontWeight.bold),
            icon: const Icon(Icons.arrow_drop_down, color: Color.fromARGB(255, 197, 215, 255)),
            items: _dayOptions.map((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Row(
                  children: [
                    const Icon(Icons.calendar_view_day, size: 18, color: Color.fromARGB(255, 197, 215, 255)),
                    const SizedBox(width: 8), Text(value),
                  ],
                ),
              );
            }).toList(),
            onChanged: (value) => _updateScheduleDay(index, value),
          ),
        ),
      ],
    );
  }

  // Time dropdown: only :00 and :30 options (e.g. 12:00, 12:30, 1:00, 1:30)
  Widget _buildTimeDropdown(String label, TimeOfDay? time, ValueChanged<TimeOfDay?> onChanged) {
    final TimeOfDay? currentValue =
        (time != null && _timeOptions.contains(time)) ? time : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(left: 8.0, bottom: 6.0), child: Text(label, style: const TextStyle(color: Colors.grey, fontFamily: 'DMSans', fontSize: 12))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12), decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color.fromARGB(76, 197, 215, 255), width: 1.5)),
          child: DropdownButton<TimeOfDay>(
            value: currentValue, isExpanded: true, underline: const SizedBox(), dropdownColor: const Color.fromARGB(255, 5, 14, 36),
            menuMaxHeight: 320,
            hint: const Text('--:--', style: TextStyle(color: Colors.white, fontFamily: 'DMSans', fontSize: 16, fontWeight: FontWeight.bold)),
            style: const TextStyle(color: Colors.white, fontFamily: 'DMSans', fontSize: 16, fontWeight: FontWeight.bold),
            icon: const Icon(Icons.arrow_drop_down, color: Color.fromARGB(255, 197, 215, 255)),
            items: _timeOptions.map((TimeOfDay value) {
              return DropdownMenuItem<TimeOfDay>(
                value: value,
                child: Text(_formatTime(value)),
              );
            }).toList(),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}