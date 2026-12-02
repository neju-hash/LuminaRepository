import 'package:flutter/material.dart';

class SubjectSchedule {
  String subjectName;
  TimeOfDay? startTime;
  TimeOfDay? endTime;
  String scheduleType;
  DateTime? date; // Added to support the DatePicker
  String? days; // Single weekday name, e.g. "Monday"
  String room; // e.g. "Lab 504"
  String instructor; // e.g. "Mr. Alberto"

  SubjectSchedule({
    required this.subjectName,
    this.startTime,
    this.endTime,
    this.scheduleType = 'Lecture',
    this.date,
    this.days,
    this.room = '',
    this.instructor = '',
  });

  // ---------- Used by the dashboard ----------

  static const Map<String, int> dayNumbers = {
    'Monday': 1,
    'Tuesday': 2,
    'Wednesday': 3,
    'Thursday': 4,
    'Friday': 5,
  };

  /// 1 = Monday ... 5 = Friday (same as DateTime.weekday)
  int? get dayNumber => days == null ? null : dayNumbers[days];

  int? get startMinutes =>
      startTime == null ? null : startTime!.hour * 60 + startTime!.minute;

  int? get endMinutes =>
      endTime == null ? null : endTime!.hour * 60 + endTime!.minute;

  /// "10:00 AM - 1:00 PM"
  String get timeRange {
    if (startTime == null || endTime == null) return '--';
    return '${formatTime(startTime!)} - ${formatTime(endTime!)}';
  }

  // ---------- Saving ----------

  Map<String, dynamic> toJson() => {
        'subjectName': subjectName,
        'startMinutes': startMinutes,
        'endMinutes': endMinutes,
        'scheduleType': scheduleType,
        'days': days,
        'room': room,
        'instructor': instructor,
      };

  factory SubjectSchedule.fromJson(Map<String, dynamic> json) {
    TimeOfDay? fromMinutes(int? m) =>
        m == null ? null : TimeOfDay(hour: m ~/ 60, minute: m % 60);

    return SubjectSchedule(
      subjectName: (json['subjectName'] as String?) ?? '',
      startTime: fromMinutes(json['startMinutes'] as int?),
      endTime: fromMinutes(json['endMinutes'] as int?),
      scheduleType: (json['scheduleType'] as String?) ?? 'Lecture',
      days: json['days'] as String?,
      room: (json['room'] as String?) ?? '',
      instructor: (json['instructor'] as String?) ?? '',
    );
  }

  String formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  int? getDurationMinutes() {
    if (startTime == null || endTime == null) return null;
    
    int startMinutes = startTime!.hour * 60 + startTime!.minute;
    int endMinutes = endTime!.hour * 60 + endTime!.minute;
    
    if (endMinutes < startMinutes) {
      endMinutes += 24 * 60; // Handle overnight wrap-around
    }
    
    return endMinutes - startMinutes;
  }

  String getDurationDisplay() {
    final minutes = getDurationMinutes();
    if (minutes == null) return '--';
    
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;
    
    if (hours > 0) {
      return remainingMinutes > 0 ? '${hours}h ${remainingMinutes}m' : '${hours}h';
    }
    return '${remainingMinutes}m';
  }

  String suggestScheduleType() {
    final minutes = getDurationMinutes();
    if (minutes == null) return 'Unknown';
    
    if (minutes >= 180) { // 3 hours or more usually means Lab
      return 'Lab';
    } else if (minutes <= 120) { // 2 hours or less usually means Lecture
      return 'Lecture';
    }
    return 'Both';
  }

  IconData getScheduleIcon() {
    switch (scheduleType) {
      case 'Lab':
        return Icons.science_outlined;
      case 'Lecture':
        return Icons.menu_book_outlined;
      default:
        return Icons.auto_awesome_outlined;
    }
  }

  Color getScheduleColor() {
    switch (scheduleType) {
      case 'Lab':
        return const Color.fromARGB(255, 255, 152, 0);
      case 'Lecture':
        return const Color.fromARGB(255, 33, 150, 243);
      default:
        return const Color.fromARGB(255, 156, 39, 176);
    }
  }
}