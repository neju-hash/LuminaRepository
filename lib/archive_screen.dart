import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import 'vault_storage.dart';

/// Archive screen showing semester folders, file lists, and deletion with confirmation.
class ArchiveScreen extends StatefulWidget {
  const ArchiveScreen({super.key});

  @override
  State<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends State<ArchiveScreen> {
  static const Color _bg = Color.fromARGB(255, 5, 7, 14);
  static const Color _dark = Color.fromARGB(255, 5, 14, 36);
  static const Color _light = Color.fromARGB(255, 197, 215, 255);
  static const Color _card = Color.fromARGB(255, 168, 196, 255);
  static const Color _red = Color.fromARGB(255, 235, 87, 60);
  static const Color _yellow = Color.fromARGB(255, 255, 193, 7);

  List<_ArchiveFolder> _folders = [];
  _ArchiveFolder? _selectedFolder;
  List<_ArchiveFile> _files = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadArchive();
  }

  Future<void> _loadArchive() async {
    final root = await VaultStorage.instance.root();
    final archiveDir = Directory(p.join(root.path, 'Archive'));

    final folders = <_ArchiveFolder>[];
    if (await archiveDir.exists()) {
      await for (final subjectDir in archiveDir.list()) {
        if (subjectDir is Directory) {
          final subjectName = p.basename(subjectDir.path);
          await for (final termDir in subjectDir.list()) {
            if (termDir is Directory) {
              final termName = p.basename(termDir.path);
              var fileCount = 0;
              var oldestDate = DateTime.now();
              await for (final file in termDir.list()) {
                if (file is File) {
                  fileCount++;
                  final stat = await file.stat();
                  if (stat.modified.isBefore(oldestDate)) {
                    oldestDate = stat.modified;
                  }
                }
              }
              if (fileCount > 0) {
                folders.add(_ArchiveFolder(
                  subject: subjectName,
                  term: termName,
                  fileCount: fileCount,
                  oldestFileDate: oldestDate,
                  directory: termDir,
                ));
              }
            }
          }
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _folders = folders;
      _loading = false;
    });
  }

  Future<void> _loadFiles(_ArchiveFolder folder) async {
    final files = <_ArchiveFile>[];
    await for (final entity in folder.directory.list()) {
      if (entity is File) {
        final stat = await entity.stat();
        files.add(_ArchiveFile(
          file: entity,
          name: p.basename(entity.path),
          size: stat.size,
          modified: stat.modified,
        ));
      }
    }
    files.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    if (!mounted) return;
    setState(() {
      _selectedFolder = folder;
      _files = files;
    });
  }

  Future<void> _deleteFile(_ArchiveFile archiveFile) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _dark,
        title: const Text('Delete permanently?',
            style: TextStyle(color: _light, fontFamily: 'DMSans')),
        content: Text(
          '"${archiveFile.name}" will be permanently deleted and cannot be recovered.',
          style: const TextStyle(color: Colors.white70, fontFamily: 'DMSans'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: _red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await archiveFile.file.delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File deleted permanently')),
      );
      // Reload the current folder
      if (_selectedFolder != null) {
        await _loadFiles(_selectedFolder!);
        await _loadArchive();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete: $e')),
      );
    }
  }

  int _daysUntilDeletion(DateTime modified) {
    const retentionDays = 30;
    final age = DateTime.now().difference(modified).inDays;
    return (retentionDays - age).clamp(0, retentionDays);
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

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
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: _light),
            onPressed: () {
              if (_selectedFolder != null) {
                setState(() {
                  _selectedFolder = null;
                  _files = [];
                });
              } else {
                Navigator.pop(context);
              }
            },
          ),
          title: Text(
            _selectedFolder == null
                ? 'Archive Vault'
                : '${_selectedFolder!.subject} · ${_selectedFolder!.term}',
            style: const TextStyle(
              color: _light,
              fontFamily: 'DMSans',
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: _light))
            : ListView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                children: [
                  if (_selectedFolder == null) ...[
                    // Info banner
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _card.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _card.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline, color: _card, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Active subjects will be archived. Previous handouts stay for 30 days before cleanup.',
                              style: TextStyle(
                                color: _light.withValues(alpha: 0.9),
                                fontFamily: 'DMSans',
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Warning banner about files to be deleted
                    if (_folders.isNotEmpty) ...[
                      Builder(
                        builder: (context) {
                          var totalFiles = 0;
                          var minDays = 30;
                          for (final folder in _folders) {
                            totalFiles += folder.fileCount;
                            final days =
                                _daysUntilDeletion(folder.oldestFileDate);
                            if (days < minDays) minDays = days;
                          }
                          if (minDays <= 0) minDays = 0;

                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: _yellow.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: _yellow.withValues(alpha: 0.5)),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.warning_amber_outlined,
                                    color: _yellow, size: 20),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    '$totalFiles PDF file${totalFiles == 1 ? '' : 's'} in Archive will be deleted in ${minDays == 0 ? '< 1' : minDays} day${minDays == 1 ? '' : 's'} to free space.',
                                    style: TextStyle(
                                      color: _light.withValues(alpha: 0.9),
                                      fontFamily: 'DMSans',
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Folder grid
                    if (_folders.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(
                            'No archived files yet.',
                            style: TextStyle(
                              color: _light.withValues(alpha: 0.6),
                              fontFamily: 'DMSans',
                              fontSize: 14,
                            ),
                          ),
                        ),
                      )
                    else
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.2,
                        children: _folders.map(_buildFolderCard).toList(),
                      ),
                  ] else ...[
                    // File list
                    if (_files.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(
                            'No files in this folder.',
                            style: TextStyle(
                              color: _light.withValues(alpha: 0.6),
                              fontFamily: 'DMSans',
                              fontSize: 14,
                            ),
                          ),
                        ),
                      )
                    else
                      ..._files.map(_buildFileTile),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _buildFolderCard(_ArchiveFolder folder) {
    final daysLeft = _daysUntilDeletion(folder.oldestFileDate);
    return GestureDetector(
      onTap: () => _loadFiles(folder),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _dark.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _light.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(Icons.archive_outlined, color: _light, size: 22),
                const Spacer(),
                if (daysLeft <= 7)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: _yellow,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${daysLeft}d',
                      style: const TextStyle(
                        color: _dark,
                        fontFamily: 'DMSans',
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${folder.fileCount} file${folder.fileCount == 1 ? '' : 's'}',
                  style: const TextStyle(
                    color: _light,
                    fontFamily: 'DMSans',
                    fontSize: 13,
                  ),
                ),
                Text(
                  folder.subject,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _light,
                    fontFamily: 'DMSans',
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  folder.term,
                  style: TextStyle(
                    color: _light.withValues(alpha: 0.7),
                    fontFamily: 'DMSans',
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFileTile(_ArchiveFile archiveFile) {
    final daysLeft = _daysUntilDeletion(archiveFile.modified);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _dark.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _light.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.insert_drive_file_outlined, color: _light, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  archiveFile.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _light,
                    fontFamily: 'DMSans',
                    fontSize: 14,
                  ),
                ),
                Text(
                  '${_formatFileSize(archiveFile.size)} · $daysLeft day${daysLeft == 1 ? '' : 's'} left',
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
            icon: Icon(Icons.delete_outline, color: _red, size: 20),
            onPressed: () => _deleteFile(archiveFile),
          ),
        ],
      ),
    );
  }
}

class _ArchiveFolder {
  final String subject;
  final String term;
  final int fileCount;
  final DateTime oldestFileDate;
  final Directory directory;

  _ArchiveFolder({
    required this.subject,
    required this.term,
    required this.fileCount,
    required this.oldestFileDate,
    required this.directory,
  });
}

class _ArchiveFile {
  final File file;
  final String name;
  final int size;
  final DateTime modified;

  _ArchiveFile({
    required this.file,
    required this.name,
    required this.size,
    required this.modified,
  });
}
