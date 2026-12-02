import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'app_state.dart';
import 'vault_storage.dart';

/// Upload handout screen with file picker, subject dropdown, and upload functionality.
class UploadHandoutScreen extends StatefulWidget {
  const UploadHandoutScreen({super.key});

  @override
  State<UploadHandoutScreen> createState() => _UploadHandoutScreenState();
}

class _UploadHandoutScreenState extends State<UploadHandoutScreen> {
  static const Color _bg = Color.fromARGB(255, 5, 7, 14);
  static const Color _dark = Color.fromARGB(255, 5, 14, 36);
  static const Color _light = Color.fromARGB(255, 197, 215, 255);
  static const Color _card = Color.fromARGB(255, 168, 196, 255);
  static const Color _red = Color.fromARGB(255, 235, 87, 60);

  final List<File> _selectedFiles = [];
  String? _selectedSubject;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    final subjects = AppState.instance.subjects;
    if (subjects.isNotEmpty) {
      _selectedSubject = subjects.first;
    }
  }

  Future<void> _pickFiles() async {
    final files = await FilePicker.pickFiles();

    if (files.isNotEmpty) {
      setState(() {
        for (final file in files) {
          if (file.path != null) {
            _selectedFiles.add(File(file.path!));
          }
        }
      });
    }
  }

  void _removeFile(int index) {
    setState(() {
      _selectedFiles.removeAt(index);
    });
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _uploadFiles() async {
    if (_selectedFiles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one file')),
      );
      return;
    }

    if (_selectedSubject == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select a subject or scan your RAF first')),
      );
      return;
    }

    setState(() => _uploading = true);

    try {
      final vault = VaultStorage.instance;
      var uploaded = 0;
      for (final file in _selectedFiles) {
        await vault.addFile(_selectedSubject!, 'Prelim', file);
        uploaded++;
      }

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text('Uploaded $uploaded file(s) to $_selectedSubject · Prelim')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _uploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjects = AppState.instance.subjects;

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
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: _light),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'Upload handout',
            style: TextStyle(
              color: _light,
              fontFamily: 'DMSans',
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        body: _uploading
            ? const Center(
                child: CircularProgressIndicator(color: _light),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                children: [
                  Text(
                    'Upload your syllabus, notes, or other handouts to organize them by subject.',
                    style: TextStyle(
                      color: _light.withValues(alpha: 0.8),
                      fontFamily: 'DMSans',
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Tap-to-browse area with dashed border
                  GestureDetector(
                    onTap: _pickFiles,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 48),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _card,
                          width: 2,
                          style: BorderStyle.solid,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.cloud_upload_outlined,
                              color: _card, size: 48),
                          const SizedBox(height: 12),
                          const Text(
                            'Tap to browse files',
                            style: TextStyle(
                              color: _card,
                              fontFamily: 'DMSans',
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'PDF, DOC, TXT, Images',
                            style: TextStyle(
                              color: _light.withValues(alpha: 0.6),
                              fontFamily: 'DMSans',
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Selected files list
                  if (_selectedFiles.isNotEmpty) ...[
                    Text(
                      'Selected files (${_selectedFiles.length})',
                      style: const TextStyle(
                        color: _light,
                        fontFamily: 'DMSans',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ..._selectedFiles.asMap().entries.map((entry) {
                      final index = entry.key;
                      final file = entry.value;
                      final size = file.lengthSync();
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _dark.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(12),
                          border:
                              Border.all(color: _light.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.insert_drive_file_outlined,
                                color: _light, size: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    file.path.split('/').last,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _light,
                                      fontFamily: 'DMSans',
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    _formatFileSize(size),
                                    style: TextStyle(
                                      color: _light.withValues(alpha: 0.6),
                                      fontFamily: 'DMSans',
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.close, color: _red, size: 20),
                              onPressed: () => _removeFile(index),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 24),
                  ],

                  // Subject dropdown
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 6),
                        child: Text(
                          'Select subject',
                          style: TextStyle(
                            color: _light.withValues(alpha: 0.7),
                            fontFamily: 'DMSans',
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: _dark.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(12),
                          border:
                              Border.all(color: _light.withValues(alpha: 0.3)),
                        ),
                        child: subjects.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(16),
                                child: Text(
                                  'No subjects available. Scan your RAF first.',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontFamily: 'DMSans',
                                    fontSize: 14,
                                  ),
                                ),
                              )
                            : DropdownButton<String>(
                                value: _selectedSubject,
                                isExpanded: true,
                                underline: const SizedBox(),
                                dropdownColor: _dark,
                                icon: const Icon(Icons.arrow_drop_down,
                                    color: _light),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontFamily: 'DMSans',
                                  fontSize: 14,
                                ),
                                items: subjects
                                    .map((s) => DropdownMenuItem(
                                        value: s,
                                        child: Text(s,
                                            overflow: TextOverflow.ellipsis)))
                                    .toList(),
                                onChanged: (v) =>
                                    setState(() => _selectedSubject = v),
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Upload button
                  ElevatedButton(
                    onPressed: _uploadFiles,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 56),
                      backgroundColor: _card,
                      foregroundColor: _dark,
                      elevation: 0,
                      textStyle: const TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: const Text('Upload and process handout'),
                  ),
                ],
              ),
      ),
    );
  }
}
