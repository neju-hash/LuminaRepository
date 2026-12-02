import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:math' as math;
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'schedule_input.dart';

// ---------------------------------------------------------------------------
// RAF PARSING
//
// The RAF is a table. Instead of guessing from words, we use WHERE the text
// is on the page:
//   * "Class No / Sec." values (e.g. 12012 / BSCS502) mark one row per course.
//   * Only text in the Course Description column (left of Class No) is used
//     as a course name.
//   * Only day + time text in the Days / Time columns is used as the schedule.
// Everything else (header, student info, rooms, instructors, fees) is ignored.
// ---------------------------------------------------------------------------

class _OcrLine {
  String text;
  final double x; // center x
  final double y; // center y
  final double width;
  final double height;
  final double slope; // tilt of this line (dy / dx)
  double yy = 0; // y after removing the page tilt
  int count = 1; // how many OCR lines were merged into this one

  _OcrLine(this.text, this.x, this.y, this.width, this.height, this.slope);
}

class _Meeting {
  final String days;
  final String time;
  final double yy;
  final bool isLab;
  final String room;
  _Meeting(this.days, this.time, this.yy, this.isLab, this.room);
}

final RegExp _timeRegex = RegExp(
    r'\d{1,2}\s*:\s*[0-9O]{2}\s*[AP]M\s*[-–—]\s*\d{1,2}\s*:\s*[0-9O]{2}\s*[AP]M',
    caseSensitive: false);
final RegExp _dayRegex =
    RegExp(r'^(Th|M|T|W|F|S)+$', caseSensitive: false);
final RegExp _classRegex = RegExp(r'\d{4,6}\s*/\s*[A-Za-z]{2,}[A-Za-z0-9]*');
final RegExp _roomRegex =
    RegExp(r'^[A-Za-z]{0,4}\s*-?\s*\d{2,4}[A-Za-z]?$');
// Lab rooms, tolerating OCR mistakes like LABSO4 for LAB504
final RegExp _labRoomRegex =
    RegExp(r'^LAB[\s-]*[0-9OSIl]{2,4}[A-Za-z]?$', caseSensitive: false);

List<_OcrLine> _collectLines(RecognizedText recognized) {
  final out = <_OcrLine>[];
  for (final block in recognized.blocks) {
    for (final line in block.lines) {
      final text = line.text.trim();
      if (text.isEmpty) continue;

      final pts = line.cornerPoints;
      if (pts.length >= 4) {
        final cx = (pts[0].x + pts[1].x + pts[2].x + pts[3].x) / 4;
        final cy = (pts[0].y + pts[1].y + pts[2].y + pts[3].y) / 4;
        final dxTop = (pts[1].x - pts[0].x).toDouble();
        final dyTop = (pts[1].y - pts[0].y).toDouble();
        final dxLeft = (pts[3].x - pts[0].x).toDouble();
        final dyLeft = (pts[3].y - pts[0].y).toDouble();
        final w = math.sqrt(dxTop * dxTop + dyTop * dyTop);
        final h = math.sqrt(dxLeft * dxLeft + dyLeft * dyLeft);
        final slope = dxTop.abs() > 1 ? dyTop / dxTop : 0.0;
        out.add(_OcrLine(text, cx, cy, w, h, slope));
      } else {
        final box = line.boundingBox;
        out.add(_OcrLine(
            text, box.center.dx, box.center.dy, box.width, box.height, 0.0));
      }
    }
  }
  return out;
}

// Median tilt of the long text lines = tilt of the photographed page
double _estimateTilt(List<_OcrLine> lines) {
  final slopes = lines
      .where((l) => l.text.length >= 8 && l.width > l.height * 4)
      .map((l) => l.slope)
      .toList()
    ..sort();
  if (slopes.isEmpty) return 0.0;
  return slopes[slopes.length ~/ 2];
}

// "LABSO4" -> "Lab 504", "406" -> "Room 406"
String _cleanRoom(String text) {
  final t = text.trim().replaceAll(RegExp(r'\s+'), ' ');
  final lab = RegExp(r'^LAB[\s-]*([0-9OSIl]{2,4}[A-Za-z]?)$', caseSensitive: false)
      .firstMatch(t);
  if (lab != null) {
    final digits = lab
        .group(1)!
        .replaceAll(RegExp(r'[Oo]'), '0')
        .replaceAll(RegExp(r'[Ss]'), '5')
        .replaceAll(RegExp(r'[IiLl]'), '1');
    return 'Lab $digits';
  }
  if (RegExp(r'^\d{2,4}[A-Za-z]?$').hasMatch(t)) return 'Room $t';
  return t;
}

// Removes the units value from the end of a course line (e.g. "... 3.00")
String _cleanCourseText(String text) {
  return text
      .replaceAll(RegExp(r'\s+\d+\.\d{2}\s*$'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

bool _looksLikeCourseName(String text) {
  if (text.length < 3) return false;
  if (RegExp(r'\d+\.\d+').hasMatch(text)) return false; // 3.00, 24.00, money
  if (text.contains(':')) return false;
  final lower = text.toLowerCase();
  if (lower.contains('description') || lower == 'units') return false;
  final letters = RegExp(r'[A-Za-z]').allMatches(text).length;
  final nonSpace = text.replaceAll(RegExp(r'\s'), '').length;
  if (nonSpace == 0 || letters / nonSpace < 0.7) return false;
  return true;
}

// Splits items (sorted top to bottom) into one group per anchor row.
// Items in a group should sit around their anchor's height.
List<List<int>> _groupByAnchors(
  List<double> ys,
  List<double> anchors,
  double lineH, {
  int maxGroup = 3,
}) {
  final n = ys.length;
  final m = anchors.length;
  final groups = List.generate(m, (_) => <int>[]);
  if (m == 0 || n == 0) return groups;

  final limit = math.max(maxGroup, (n / m).ceil());
  final emptyCost = 3 * lineH * lineH;
  const inf = 1e18;

  final dp = List.generate(n + 1, (_) => List<double>.filled(m + 1, inf));
  final back = List.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
  dp[0][0] = 0;

  for (int j = 1; j <= m; j++) {
    for (int i = 0; i <= n; i++) {
      for (int t = i; t >= 0 && i - t <= limit; t--) {
        if (dp[t][j - 1] >= inf) continue;
        final g = i - t;
        double cost;
        if (g == 0) {
          cost = emptyCost;
        } else {
          cost = 0;
          for (int k = 0; k < g; k++) {
            final expected = anchors[j - 1] + (k - (g - 1) / 2) * lineH;
            final d = ys[t + k] - expected;
            cost += d * d;
          }
        }
        final total = dp[t][j - 1] + cost;
        if (total < dp[i][j]) {
          dp[i][j] = total;
          back[i][j] = t;
        }
      }
    }
  }

  if (dp[n][m] >= inf) return groups;

  int i = n;
  for (int j = m; j >= 1; j--) {
    final t = back[i][j];
    for (int k = t; k < i; k++) {
      groups[j - 1].add(k);
    }
    i = t;
  }
  return groups;
}

// Returns one entry per class meeting: {'name', 'days', 'time'}
List<Map<String, String>> _parseRafLines(List<_OcrLine> lines) {
  if (lines.length < 3) return [];

  // 1. Remove the page tilt so table rows line up horizontally
  final tilt = _estimateTilt(lines);
  for (final l in lines) {
    l.yy = l.y - tilt * l.x;
  }
  final heights = lines.map((l) => l.height).toList()..sort();
  final h = heights[heights.length ~/ 2];

  // 2. Anchors: the "Class No / Sec." values, one per course
  final anchors = lines.where((l) => _classRegex.hasMatch(l.text)).toList()
    ..sort((a, b) => a.yy.compareTo(b.yy));
  if (anchors.isEmpty) return [];
  final anchorYs = anchors.map((a) => a.yy).toList();
  final anchorLeft = anchors.map((a) => a.x - a.width / 2).reduce(math.min);
  final firstY = anchorYs.first;
  final lastY = anchorYs.last;

  // 3. Table area: below "Course Description", above "Total Units"/"Financial"
  // The table can only extend a little below the last Class No row.
  double top = firstY - 4 * h;
  double bottom = lastY + 2.5 * h;

  // Top: the "Course Description" header (closest one above the first row)
  _OcrLine? header;
  for (final l in lines) {
    final t = l.text.toLowerCase();
    if ((t.contains('descri') || t.contains('course')) &&
        l.yy < firstY &&
        (header == null || l.yy > header.yy)) {
      header = l;
    }
  }
  if (header != null) top = header.yy + 0.5 * header.height;
  final double colLeft =
      header != null ? header.x - header.width / 2 - 2 * h : -1e9;

  // Bottom: stop at anything from the Financial part of the form
  const stopWords = [
    'total unit',
    'financial',
    'student group',
    'tertiary',
    'charges',
    'payment',
    'sponsorship',
    'tuition',
  ];
  for (final l in lines) {
    if (l.yy <= lastY - h) continue; // only look below the last course row
    final t = l.text.toLowerCase();
    if (stopWords.any((w) => t.contains(w))) {
      bottom = math.min(bottom, l.yy - 0.5 * l.height);
    }
  }

  // 4. Collect only what we need from inside the table area
  final courseLines = <_OcrLine>[];
  final timeLines = <_OcrLine>[];
  final dayLines = <_OcrLine>[];
  final roomLines = <_OcrLine>[];
  for (final l in lines) {
    if (l.yy <= top || l.yy >= bottom) continue;

    if (_timeRegex.hasMatch(l.text)) {
      timeLines.add(l);
      continue;
    }
    if (l.x > anchorLeft) {
      // Right side of the table: only days and rooms are useful here
      if (_dayRegex.hasMatch(l.text)) {
        dayLines.add(l);
      } else if (_roomRegex.hasMatch(l.text) ||
          _labRoomRegex.hasMatch(l.text)) {
        roomLines.add(l);
      }
      continue;
    }
    // Left side of the table = Course Description column
    if (l.x - l.width / 2 < colLeft) continue;
    final name = _cleanCourseText(l.text);
    if (_looksLikeCourseName(name)) {
      l.text = name;
      courseLines.add(l);
    }
  }
  courseLines.sort((a, b) => a.yy.compareTo(b.yy));
  timeLines.sort((a, b) => a.yy.compareTo(b.yy));

  // 5. Join wrapped course names, e.g. "(Cybersecurity Fundamentals)"
  final items = <_OcrLine>[];
  for (final l in courseLines) {
    final continues = items.isNotEmpty &&
        (l.text.startsWith('(') || RegExp(r'^[a-z]').hasMatch(l.text));
    if (continues) {
      final prev = items.last;
      prev.yy = (prev.yy * prev.count + l.yy) / (prev.count + 1);
      prev.count++;
      prev.text = '${prev.text} ${l.text}';
    } else {
      items.add(l);
    }
  }

  // 6. Pair each time with its day
  final usedDays = <_OcrLine>{};
  final meetings = <_Meeting>[];
  for (final t in timeLines) {
    final m = _timeRegex.firstMatch(t.text)!;
    final time = m
        .group(0)!
        .replaceAll(RegExp(r'[Oo]'), '0')
        .replaceAll(RegExp(r'[–—]'), '-')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    String day = '';
    final prefix = t.text.substring(0, m.start).trim();
    if (prefix.isNotEmpty && _dayRegex.hasMatch(prefix)) {
      day = prefix;
    } else {
      _OcrLine? best;
      double bestDist = h * 1.2;
      for (final d in dayLines) {
        if (usedDays.contains(d) || d.x > t.x) continue;
        final dist = (d.yy - t.yy).abs();
        if (dist < bestDist) {
          best = d;
          bestDist = dist;
        }
      }
      if (best != null) {
        usedDays.add(best);
        day = best.text;
      }
    }

    // A room like LAB504 means this row is the lab part of the row above it
    final sameLine = t.text.substring(m.end).trim();
    bool isLab = sameLine.toUpperCase().startsWith('LAB');
    String room = '';
    if (_roomRegex.hasMatch(sameLine) || _labRoomRegex.hasMatch(sameLine)) {
      room = _cleanRoom(sameLine);
    }
    if (!isLab) {
      _OcrLine? nearest;
      double nearestDist = h * 1.2;
      for (final r in roomLines) {
        if (r.x < t.x) continue;
        final dist = (r.yy - t.yy).abs();
        if (dist < nearestDist) {
          nearest = r;
          nearestDist = dist;
        }
      }
      if (nearest != null) {
        if (room.isEmpty) room = _cleanRoom(nearest.text);
        if (nearest.text.toUpperCase().startsWith('LAB')) isLab = true;
      }
    }

    meetings.add(_Meeting(day, time, t.yy, isLab, room));
  }

  // 7. Match meetings to courses
  // First try: a lab row belongs to the row above it. If that gives exactly
  // one group per course, we are done. Otherwise use the row positions.
  final labGroups = <List<int>>[];
  for (int i = 0; i < meetings.length; i++) {
    if (meetings[i].isLab && labGroups.isNotEmpty) {
      labGroups.last.add(i);
    } else {
      labGroups.add([i]);
    }
  }

  List<List<int>> meetingGroups;
  if (labGroups.length == anchors.length) {
    meetingGroups = labGroups;
  } else {
    final diffs = <double>[];
    for (int i = 1; i < meetings.length; i++) {
      final d = meetings[i].yy - meetings[i - 1].yy;
      if (d > 1) diffs.add(d);
    }
    diffs.sort();
    final rowPitch = diffs.isEmpty ? h * 1.1 : diffs[diffs.length ~/ 2];
    meetingGroups = _groupByAnchors(
      meetings.map((m) => m.yy).toList(),
      anchorYs,
      rowPitch,
      maxGroup: 4,
    );
  }

  final courseGroups = _groupByAnchors(
    items.map((l) => l.yy).toList(),
    anchorYs,
    h * 1.2,
    maxGroup: 3,
  );

  // 8. Build the result: course name + day + time
  final result = <Map<String, String>>[];
  for (int k = 0; k < anchors.length; k++) {
    final name = courseGroups[k]
        .map((i) => items[i].text)
        .join(' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (name.isEmpty) continue;

    final group = k < meetingGroups.length ? meetingGroups[k] : <int>[];
    if (group.isEmpty) {
      result.add({'name': name, 'days': '', 'time': '', 'room': '', 'type': ''});
    } else {
      for (final i in group) {
        result.add({
          'name': name,
          'days': meetings[i].days,
          'time': meetings[i].time,
          'room': meetings[i].room,
          'type': meetings[i].isLab ? 'Lab' : '',
        });
      }
    }
  }
  return result;
}

// ---------------------------------------------------------------------------
// SCREEN
// ---------------------------------------------------------------------------

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  File? image;
  final picker = ImagePicker();
  final textRecognizer = TextRecognizer();

  // One entry per class meeting: 'name', 'days', and 'time'
  List<Map<String, String>> extractedSubjects = [];
  bool isProcessing = false;

  @override
  void dispose() {
    textRecognizer.close();
    super.dispose();
  }

  Future<void> pickImage(ImageSource source) async {
    final pickedFile = await picker.pickImage(source: source);

    if (pickedFile != null) {
      setState(() {
        image = File(pickedFile.path);
        extractedSubjects = [];
      });
      await extractTextFromImage();
    }
  }

  Future<void> extractTextFromImage() async {
    if (image == null) return;
    setState(() {
      isProcessing = true;
    });

    try {
      final inputImage = InputImage.fromFile(image!);
      final RecognizedText recognizedText =
          await textRecognizer.processImage(inputImage);

      List<Map<String, String>> subjects =
          _parseRafLines(_collectLines(recognizedText));

      setState(() {
        extractedSubjects = subjects;
        isProcessing = false;
      });

      if (subjects.isEmpty && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No subjects found. Please try a clearer photo.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      setState(() {
        isProcessing = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  void proceedToScheduleInput() {
    if (extractedSubjects.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (context) => ScheduleInputScreen(subjects: extractedSubjects)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uniqueSubjects = extractedSubjects.map((s) => s['name']).toSet().length;

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 5, 7, 14),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.grey),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Upload RAF',
            style: TextStyle(
                color: Color.fromARGB(255, 197, 215, 255),
                fontFamily: 'DMSans',
                fontSize: 20,
                fontWeight: FontWeight.bold)),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 340,
                width: 340,
                child: image != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(image!, fit: BoxFit.cover))
                    : Container(
                        decoration: BoxDecoration(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: const Color.fromARGB(76, 158, 158, 158),
                                width: 1.0)),
                        child: const Center(
                            child: Text("No image uploaded..",
                                style:
                                    TextStyle(color: Colors.grey, fontSize: 16))),
                      ),
              ),
              const SizedBox(height: 20),

              if (isProcessing)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color.fromARGB(255, 197, 215, 255))),
                      SizedBox(width: 10),
                      Text('Extracting subjects...',
                          style: TextStyle(
                              color: Color.fromARGB(255, 197, 215, 255),
                              fontFamily: 'DMSans',
                              fontSize: 14)),
                    ],
                  ),
                ),

              if (extractedSubjects.isNotEmpty && !isProcessing)
                Container(
                  width: 340,
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: const Color.fromARGB(255, 5, 14, 36),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: const Color.fromARGB(76, 197, 215, 255),
                          width: 1.0)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Extracted Subjects:',
                          style: TextStyle(
                              color: Color.fromARGB(255, 197, 215, 255),
                              fontFamily: 'DMSans',
                              fontSize: 16,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      ...extractedSubjects.asMap().entries.map((entry) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 2.0),
                                child: Icon(Icons.check_circle_outline,
                                    color: Colors.green, size: 16),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(entry.value['name']!,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontFamily: 'DMSans',
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600)),
                                    if (entry.value['days']!.isNotEmpty ||
                                        entry.value['time']!.isNotEmpty)
                                      Text(
                                          'Day: ${entry.value['days']!.isEmpty ? '--' : entry.value['days']}  |  Time: ${entry.value['time']!.isEmpty ? '--' : entry.value['time']}',
                                          style: TextStyle(
                                              color: Colors.grey[400],
                                              fontFamily: 'DMSans',
                                              fontSize: 11)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      Text(
                          '$uniqueSubjects subjects, ${extractedSubjects.length} class meetings found',
                          style: TextStyle(
                              color: Colors.grey[400],
                              fontFamily: 'DMSans',
                              fontSize: 12,
                              fontStyle: FontStyle.italic)),
                    ],
                  ),
                ),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    onPressed:
                        isProcessing ? null : () => pickImage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Take Photo'),
                    style: ElevatedButton.styleFrom(
                        minimumSize: const Size(140, 50),
                        backgroundColor: const Color.fromARGB(255, 5, 14, 36),
                        foregroundColor: const Color.fromARGB(255, 197, 215, 255),
                        textStyle: const TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 15,
                            fontWeight: FontWeight.bold)),
                  ),
                  ElevatedButton.icon(
                    onPressed: isProcessing
                        ? null
                        : () => pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Gallery'),
                    style: ElevatedButton.styleFrom(
                        minimumSize: const Size(140, 50),
                        backgroundColor: const Color.fromARGB(255, 5, 14, 36),
                        foregroundColor: const Color.fromARGB(255, 197, 215, 255),
                        textStyle: const TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 15,
                            fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              ElevatedButton(
                onPressed: isProcessing ? null : proceedToScheduleInput,
                style: ElevatedButton.styleFrom(
                    minimumSize: const Size(280, 70),
                    backgroundColor: const Color.fromARGB(255, 5, 14, 36),
                    foregroundColor: const Color.fromARGB(255, 197, 215, 255),
                    textStyle: const TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 22,
                        fontWeight: FontWeight.bold),
                    shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(15.0)))),
                child: const Text('Add Schedule'),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}