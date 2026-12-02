import 'package:flutter/material.dart';

import 'app_state.dart';
import 'archive_screen.dart';
import 'settings_screen.dart';

/// Navigation drawer shown in dashboard and file manager.
/// Profile header, menu items (Calendar, Theme, Settings, Archive), and footer.
class AppDrawer extends StatefulWidget {
  const AppDrawer({super.key});

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  static const Color _dark = Color.fromARGB(255, 5, 14, 36);
  static const Color _light = Color.fromARGB(255, 197, 215, 255);
  static const Color _card = Color.fromARGB(255, 168, 196, 255);
  static const Color _badge = Color.fromARGB(255, 235, 87, 60);

  bool _isDarkMode = true; // Default theme

  @override
  Widget build(BuildContext context) {
    final app = AppState.instance;
    final userName = app.userName.isEmpty ? 'User' : app.userName;
    final semester = app.semester ?? 'No semester set';

    return Drawer(
      backgroundColor: _dark,
      child: SafeArea(
        child: Column(
          children: [
            // Profile Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: _card,
                    child: Text(
                      userName[0].toUpperCase(),
                      style: const TextStyle(
                        color: _dark,
                        fontFamily: 'DMSans',
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    userName,
                    style: const TextStyle(
                      color: _light,
                      fontFamily: 'DMSans',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'BSCS - C502',
                    style: TextStyle(
                      color: _light.withValues(alpha: 0.8),
                      fontFamily: 'DMSans',
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _badge,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      semester,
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
            ),
            const Divider(color: Colors.white24, thickness: 1, height: 1),

            // Menu Items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  ListTile(
                    leading: const Icon(Icons.calendar_today_outlined,
                        color: _light),
                    title: const Text(
                      'My Calendar',
                      style: TextStyle(color: _light, fontFamily: 'DMSans'),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      // Navigate to calendar - for now just show snackbar
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Calendar coming soon...')),
                      );
                    },
                  ),
                  ExpansionTile(
                    leading: const Icon(Icons.palette_outlined, color: _light),
                    title: const Text(
                      'Theme',
                      style: TextStyle(color: _light, fontFamily: 'DMSans'),
                    ),
                    iconColor: _light,
                    collapsedIconColor: _light,
                    children: [
                      RadioListTile<bool>(
                        value: true,
                        groupValue: _isDarkMode,
                        onChanged: (v) {
                          setState(() => _isDarkMode = v ?? true);
                        },
                        title: const Text(
                          'Dark Mode',
                          style:
                              TextStyle(color: _light, fontFamily: 'DMSans'),
                        ),
                        activeColor: _card,
                      ),
                      RadioListTile<bool>(
                        value: false,
                        groupValue: _isDarkMode,
                        onChanged: (v) {
                          setState(() => _isDarkMode = v ?? true);
                        },
                        title: const Text(
                          'Light Mode',
                          style:
                              TextStyle(color: _light, fontFamily: 'DMSans'),
                        ),
                        activeColor: _card,
                      ),
                    ],
                  ),
                  ListTile(
                    leading: const Icon(Icons.settings_outlined, color: _light),
                    title: const Text(
                      'Settings',
                      style: TextStyle(color: _light, fontFamily: 'DMSans'),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const SettingsScreen()),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.archive_outlined, color: _light),
                    title: const Text(
                      'Archive Vault',
                      style: TextStyle(color: _light, fontFamily: 'DMSans'),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const ArchiveScreen()),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Footer
            const Divider(color: Colors.white24, thickness: 1, height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Lumina v1.0.0 - STI Global City',
                style: TextStyle(
                  color: _light.withValues(alpha: 0.6),
                  fontFamily: 'DMSans',
                  fontSize: 11,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
