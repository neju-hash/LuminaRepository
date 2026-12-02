import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import 'app_state.dart';
import 'models/subject_schedule.dart';
import 'schedule_editor.dart';

/// Calendar screen with Month/Week/Day views displaying schedule entries.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  static const Color _bg = Color.fromARGB(255, 5, 7, 14);
  static const Color _dark = Color.fromARGB(255, 5, 14, 36);
  static const Color _light = Color.fromARGB(255, 197, 215, 255);
  static const Color _card = Color.fromARGB(255, 168, 196, 255);

  final AppState _app = AppState.instance;

  // View mode: 0 = Month, 1 = Week, 2 = Day
  int _viewMode = 0;

  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  @override
  void initState() {
    super.initState();
    _app.addListener(_refresh);
  }

  @override
  void dispose() {
    _app.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  // Get schedules for a specific date
  List<SubjectSchedule> _getSchedulesForDate(DateTime date) {
    return _app.schedules.where((s) {
      if (s.dayNumber == null) return false;
      return s.dayNumber == date.weekday;
    }).toList()
      ..sort((a, b) {
        final aMin = a.startMinutes ?? 0;
        final bMin = b.startMinutes ?? 0;
        return aMin.compareTo(bMin);
      });
  }

  // Check if a date has any schedules
  bool _hasSchedules(DateTime date) {
    return _app.schedules.any((s) => s.dayNumber == date.weekday);
  }

  // Get schedules for the selected week
  List<SubjectSchedule> _getWeekSchedules() {
    final weekStart = _selectedDay.subtract(Duration(days: _selectedDay.weekday - 1));
    final schedules = <SubjectSchedule>[];
    
    for (int i = 0; i < 7; i++) {
      final date = weekStart.add(Duration(days: i));
      schedules.addAll(_getSchedulesForDate(date));
    }
    
    return schedules..sort((a, b) {
      final aMin = a.startMinutes ?? 0;
      final bMin = b.startMinutes ?? 0;
      return aMin.compareTo(bMin);
    });
  }

  void _changeDate(int delta) {
    setState(() {
      if (_viewMode == 0) {
        // Month view: change month
        _focusedDay = DateTime(_focusedDay.year, _focusedDay.month + delta, 1);
      } else if (_viewMode == 1) {
        // Week view: change week
        _selectedDay = _selectedDay.add(Duration(days: delta * 7));
        _focusedDay = _selectedDay;
      } else {
        // Day view: change day
        _selectedDay = _selectedDay.add(Duration(days: delta));
        _focusedDay = _selectedDay;
      }
    });
  }

  String _getDateTitle() {
    if (_viewMode == 0) {
      // Month view
      final months = [
        'January', 'February', 'March', 'April', 'May', 'June',
        'July', 'August', 'September', 'October', 'November', 'December'
      ];
      return '${months[_focusedDay.month - 1]} ${_focusedDay.year}';
    } else if (_viewMode == 1) {
      // Week view
      final weekStart = _selectedDay.subtract(Duration(days: _selectedDay.weekday - 1));
      final weekEnd = weekStart.add(const Duration(days: 6));
      final months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      if (weekStart.month == weekEnd.month) {
        return '${months[weekStart.month - 1]} ${weekStart.day}-${weekEnd.day}, ${weekStart.year}';
      }
      return '${months[weekStart.month - 1]} ${weekStart.day} - ${months[weekEnd.month - 1]} ${weekEnd.day}, ${weekStart.year}';
    } else {
      // Day view
      final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
      final months = [
        'January', 'February', 'March', 'April', 'May', 'June',
        'July', 'August', 'September', 'October', 'November', 'December'
      ];
      return '${days[_selectedDay.weekday - 1]} - ${months[_selectedDay.month - 1]} ${_selectedDay.day}, ${_selectedDay.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_dark, _bg],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildViewToggle(),
              _buildDateNavigation(),
              Expanded(
                child: _viewMode == 0
                    ? _buildMonthView()
                    : _viewMode == 1
                        ? _buildWeekView()
                        : _buildDayView(),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showScheduleEditor(context),
        backgroundColor: _card,
        child: const Icon(Icons.add, color: _dark, size: 28),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: _light),
          ),
          const SizedBox(width: 8),
          const Text(
            'My Calendar',
            style: TextStyle(
              color: _light,
              fontFamily: 'DMSans',
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildViewToggle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _buildToggleButton('Month', 0),
          const SizedBox(width: 8),
          _buildToggleButton('Week', 1),
          const SizedBox(width: 8),
          _buildToggleButton('Day', 2),
        ],
      ),
    );
  }

  Widget _buildToggleButton(String label, int mode) {
    final isSelected = _viewMode == mode;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _viewMode = mode),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? _card : _dark,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? _dark : _light,
              fontFamily: 'DMSans',
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDateNavigation() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: _card.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: () => _changeDate(-1),
              icon: const Icon(Icons.chevron_left, color: _light),
            ),
            Expanded(
              child: Text(
                _getDateTitle(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _light,
                  fontFamily: 'DMSans',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              onPressed: () => _changeDate(1),
              icon: const Icon(Icons.chevron_right, color: _light),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthView() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: _card.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TableCalendar(
              firstDay: DateTime(2020, 1, 1),
              lastDay: DateTime(2030, 12, 31),
              focusedDay: _focusedDay,
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
              },
              onPageChanged: (focusedDay) {
                setState(() => _focusedDay = focusedDay);
              },
              calendarFormat: CalendarFormat.month,
              startingDayOfWeek: StartingDayOfWeek.sunday,
              headerVisible: false,
              calendarStyle: CalendarStyle(
                defaultTextStyle: const TextStyle(
                  color: _light,
                  fontFamily: 'DMSans',
                ),
                weekendTextStyle: const TextStyle(
                  color: _light,
                  fontFamily: 'DMSans',
                ),
                outsideTextStyle: TextStyle(
                  color: _light.withValues(alpha: 0.3),
                  fontFamily: 'DMSans',
                ),
                selectedDecoration: BoxDecoration(
                  color: _card,
                  shape: BoxShape.circle,
                ),
                selectedTextStyle: const TextStyle(
                  color: _dark,
                  fontFamily: 'DMSans',
                  fontWeight: FontWeight.bold,
                ),
                todayDecoration: BoxDecoration(
                  color: _card.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                todayTextStyle: const TextStyle(
                  color: _light,
                  fontFamily: 'DMSans',
                  fontWeight: FontWeight.bold,
                ),
                markerDecoration: const BoxDecoration(
                  color: _light,
                  shape: BoxShape.circle,
                ),
                markersAlignment: Alignment.bottomCenter,
              ),
              daysOfWeekStyle: const DaysOfWeekStyle(
                weekdayStyle: TextStyle(
                  color: _light,
                  fontFamily: 'DMSans',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
                weekendStyle: TextStyle(
                  color: _light,
                  fontFamily: 'DMSans',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              eventLoader: (day) {
                return _hasSchedules(day) ? [1] : [];
              },
            ),
          ),
          const SizedBox(height: 16),
          Expanded(child: _buildDayScheduleList()),
        ],
      ),
    );
  }

  Widget _buildWeekView() {
    final weekStart = _selectedDay.subtract(Duration(days: _selectedDay.weekday - 1));
    final schedules = _getWeekSchedules();

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Week header
            Container(
              height: 50,
              margin: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  const SizedBox(width: 50), // Time column space
                  for (int i = 0; i < 7; i++)
                    Expanded(
                      child: Center(
                        child: Text(
                          ['SU', 'M', 'T', 'W', 'TH', 'F', 'SA'][i],
                          style: const TextStyle(
                            color: _light,
                            fontFamily: 'DMSans',
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Time grid
            SizedBox(
              height: 600,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Time labels
                  SizedBox(
                    width: 50,
                    child: Column(
                      children: [
                        for (int hour = 1; hour <= 7; hour++)
                          SizedBox(
                            height: 80,
                            child: Text(
                              '${hour}AM',
                              style: TextStyle(
                                color: _light.withValues(alpha: 0.6),
                                fontFamily: 'DMSans',
                                fontSize: 10,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Grid
                  Expanded(
                    child: Stack(
                      children: [
                        // Grid lines
                        Column(
                          children: [
                            for (int hour = 1; hour <= 7; hour++)
                              Container(
                                height: 80,
                                decoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(
                                      color: _light.withValues(alpha: 0.1),
                                      width: 1,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        // Schedule blocks
                        ...schedules.map((schedule) {
                          final startMin = schedule.startMinutes ?? 0;
                          final endMin = schedule.endMinutes ?? 0;
                          final dayIndex = (schedule.dayNumber ?? 1) - 1;
                          
                          // Convert to hours from 1 AM
                          final startHour = startMin / 60;
                          final endHour = endMin / 60;
                          
                          // Position relative to 1 AM (60 minutes)
                          final top = (startHour - 1) * 80;
                          final height = (endHour - startHour) * 80;
                          
                          final dayOffset = weekStart.weekday - 1; // Adjust for week starting Sunday
                          final columnIndex = (dayIndex - dayOffset + 7) % 7;
                          
                          return Positioned(
                            left: columnIndex * (MediaQuery.of(context).size.width - 82) / 7,
                            top: top,
                            width: (MediaQuery.of(context).size.width - 82) / 7 - 4,
                            height: height - 4,
                            child: Container(
                              margin: const EdgeInsets.all(2),
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: _card,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    schedule.subjectName,
                                    style: const TextStyle(
                                      color: _dark,
                                      fontFamily: 'DMSans',
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (height > 30) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      schedule.timeRange,
                                      style: TextStyle(
                                        color: _dark.withValues(alpha: 0.8),
                                        fontFamily: 'DMSans',
                                        fontSize: 8,
                                      ),
                                    ),
                                    if (schedule.room.isNotEmpty)
                                      Text(
                                        schedule.room,
                                        style: TextStyle(
                                          color: _dark.withValues(alpha: 0.8),
                                          fontFamily: 'DMSans',
                                          fontSize: 8,
                                        ),
                                      ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildDayScheduleList(),
          ],
        ),
      ),
    );
  }

  Widget _buildDayView() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: _buildDayScheduleList(),
    );
  }

  Widget _buildDayScheduleList() {
    final schedules = _getSchedulesForDate(_selectedDay);

    if (schedules.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_busy, color: _light.withValues(alpha: 0.5), size: 64),
            const SizedBox(height: 16),
            Text(
              'No classes scheduled',
              style: TextStyle(
                color: _light.withValues(alpha: 0.7),
                fontFamily: 'DMSans',
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: schedules.length,
      itemBuilder: (context, index) {
        final schedule = schedules[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    schedule.getScheduleIcon(),
                    color: _dark,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      schedule.subjectName,
                      style: const TextStyle(
                        color: _dark,
                        fontFamily: 'DMSans',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.access_time, color: _dark.withValues(alpha: 0.7), size: 16),
                  const SizedBox(width: 4),
                  Text(
                    schedule.timeRange,
                    style: TextStyle(
                      color: _dark.withValues(alpha: 0.8),
                      fontFamily: 'DMSans',
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              if (schedule.room.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.room, color: _dark.withValues(alpha: 0.7), size: 16),
                    const SizedBox(width: 4),
                    Text(
                      schedule.room,
                      style: TextStyle(
                        color: _dark.withValues(alpha: 0.8),
                        fontFamily: 'DMSans',
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
              if (schedule.instructor.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.person, color: _dark.withValues(alpha: 0.7), size: 16),
                    const SizedBox(width: 4),
                    Text(
                      schedule.instructor,
                      style: TextStyle(
                        color: _dark.withValues(alpha: 0.8),
                        fontFamily: 'DMSans',
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
