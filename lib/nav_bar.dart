import 'package:flutter/material.dart';
import 'app_state.dart';
import 'calculator.dart';
import 'dashboard.dart';
import 'file_manager.dart';

enum NavTab { dashboard, fileManager, calculator }

/// Bottom bar shared by the Dashboard and the File Manager.
/// [onAdd] is what the round "+" button does on that screen.
class LuminaNavBar extends StatelessWidget {
  static const Color _dark = Color.fromARGB(255, 5, 14, 36);
  static const Color _card = Color.fromARGB(255, 168, 196, 255);

  final NavTab current;
  final VoidCallback onAdd;
  final String? addLabel;

  const LuminaNavBar({
    super.key,
    required this.current,
    required this.onAdd,
    this.addLabel,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Row(
          children: [
            Expanded(
              child: Container(
                height: 64,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: _dark,
                  borderRadius: BorderRadius.circular(32),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _item(Icons.grid_view_rounded, 'Dashboard',
                        NavTab.dashboard, () {
                      if (current == NavTab.dashboard) return;
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const DashboardScreen()),
                      );
                    }),
                    _item(Icons.folder_open, 'File Manager',
                        NavTab.fileManager, () {
                      if (current == NavTab.fileManager) return;
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const FileManagerScreen()),
                      );
                    }),
                    _item(Icons.calculate_outlined, 'Calculator',
                        NavTab.calculator, () {
                      // null = calculator shows its default test subjects
                      final subjects = AppState.instance.subjects;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => GwaScreen(
                                subjects: subjects.isEmpty ? null : subjects)),
                      );
                    }),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: onAdd,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: const BoxDecoration(
                      color: _card,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.add, color: _dark, size: 28),
                  ),
                ),
                if (addLabel != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    addLabel!,
                    style: const TextStyle(
                      color: Colors.grey,
                      fontFamily: 'DMSans',
                      fontSize: 9,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _item(
      IconData icon, String label, NavTab tab, VoidCallback onTap) {
    final selected = tab == current;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? _card.withValues(alpha: 0.25) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: selected ? _card : Colors.grey, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: selected ? _card : Colors.grey,
                fontFamily: 'DMSans',
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
