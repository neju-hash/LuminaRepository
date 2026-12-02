import 'package:flutter/material.dart';

import 'app_state.dart';

/// Settings screen with profile section, notification toggles, and storage meter.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const Color _bg = Color.fromARGB(255, 5, 7, 14);
  static const Color _dark = Color.fromARGB(255, 5, 14, 36);
  static const Color _light = Color.fromARGB(255, 197, 215, 255);
  static const Color _card = Color.fromARGB(255, 168, 196, 255);
  static const Color _badge = Color.fromARGB(255, 235, 87, 60);

  bool _pushNotifications = true;
  String _reminderTime = '30 minutes before';
  bool _deletionWarnings = true;
  
  // AI API configuration
  final TextEditingController _apiKeyController = TextEditingController();
  String _apiProvider = 'openai';

  // Mock storage values - in real app would calculate from actual files
  final double _usedGB = 2.4;
  final double _totalGB = 10.0;

  @override
  void initState() {
    super.initState();
    final app = AppState.instance;
    _apiKeyController.text = app.aiApiKey ?? '';
    _apiProvider = app.aiApiProvider ?? 'openai';
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppState.instance;
    final userName = app.userName.isEmpty ? 'User' : app.userName;
    final semester = app.semester ?? 'SY 2025-2026 1st Sem';
    final double storagePercent = (_usedGB / _totalGB).clamp(0.0, 1.0);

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
            'Settings',
            style: TextStyle(
              color: _light,
              fontFamily: 'DMSans',
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          children: [
            // Profile Section
            _sectionTitle('Profile'),
            const SizedBox(height: 12),
            _buildProfileCard(userName, semester),
            const SizedBox(height: 24),

            // Notifications Section
            _sectionTitle('Notifications'),
            const SizedBox(height: 12),
            _buildNotificationCard(),
            const SizedBox(height: 24),

            // AI Configuration Section
            _sectionTitle('AI Configuration'),
            const SizedBox(height: 12),
            _buildAIConfigCard(),
            const SizedBox(height: 24),

            // Storage Section
            _sectionTitle('Storage'),
            const SizedBox(height: 12),
            _buildStorageCard(storagePercent),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: _light,
        fontFamily: 'DMSans',
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildProfileCard(String name, String semester) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _dark.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _light.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: _card,
                child: Text(
                  name[0].toUpperCase(),
                  style: const TextStyle(
                    color: _dark,
                    fontFamily: 'DMSans',
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: _light,
                        fontFamily: 'DMSans',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'BSCS - C502',
                      style: TextStyle(
                        color: _light.withValues(alpha: 0.7),
                        fontFamily: 'DMSans',
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
    );
  }

  Widget _buildNotificationCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _dark.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _light.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Push Notifications Toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Push notifications',
                style: TextStyle(
                  color: _light,
                  fontFamily: 'DMSans',
                  fontSize: 15,
                ),
              ),
              Switch(
                value: _pushNotifications,
                onChanged: (v) => setState(() => _pushNotifications = v),
                activeThumbColor: _card,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Reminder Time Dropdown
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 6),
                child: Text(
                  'Reminder time',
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
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _light.withValues(alpha: 0.3)),
                ),
                child: DropdownButton<String>(
                  value: _reminderTime,
                  isExpanded: true,
                  underline: const SizedBox(),
                  dropdownColor: _dark,
                  icon: const Icon(Icons.arrow_drop_down, color: _light),
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'DMSans',
                    fontSize: 14,
                  ),
                  items: const [
                    DropdownMenuItem(
                        value: '15 minutes before',
                        child: Text('15 minutes before')),
                    DropdownMenuItem(
                        value: '30 minutes before',
                        child: Text('30 minutes before')),
                    DropdownMenuItem(
                        value: '1 hour before', child: Text('1 hour before')),
                    DropdownMenuItem(
                        value: '2 hours before', child: Text('2 hours before')),
                  ],
                  onChanged: (v) =>
                      setState(() => _reminderTime = v ?? _reminderTime),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Deletion Warnings Toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Deletion warnings',
                style: TextStyle(
                  color: _light,
                  fontFamily: 'DMSans',
                  fontSize: 15,
                ),
              ),
              Switch(
                value: _deletionWarnings,
                onChanged: (v) => setState(() => _deletionWarnings = v),
                activeThumbColor: _card,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAIConfigCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _dark.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _light.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // API Provider Dropdown
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 6),
                child: Text(
                  'AI Provider',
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
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _light.withValues(alpha: 0.3)),
                ),
                child: DropdownButton<String>(
                  value: _apiProvider,
                  isExpanded: true,
                  underline: const SizedBox(),
                  dropdownColor: _dark,
                  icon: const Icon(Icons.arrow_drop_down, color: _light),
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'DMSans',
                    fontSize: 14,
                  ),
                  items: const [
                    DropdownMenuItem(
                        value: 'openai', child: Text('OpenAI (GPT-4)')),
                    DropdownMenuItem(
                        value: 'gemini', child: Text('Google Gemini')),
                    DropdownMenuItem(
                        value: 'claude', child: Text('Anthropic Claude')),
                  ],
                  onChanged: (v) {
                    setState(() => _apiProvider = v ?? _apiProvider);
                    _saveAIConfig();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // API Key Input
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 6),
                child: Text(
                  'API Key',
                  style: TextStyle(
                    color: _light.withValues(alpha: 0.7),
                    fontFamily: 'DMSans',
                    fontSize: 12,
                  ),
                ),
              ),
              TextField(
                controller: _apiKeyController,
                obscureText: true,
                style: const TextStyle(
                  color: Colors.white,
                  fontFamily: 'DMSans',
                  fontSize: 14,
                ),
                decoration: InputDecoration(
                  hintText: 'Enter your API key',
                  hintStyle: TextStyle(
                    color: _light.withValues(alpha: 0.5),
                    fontFamily: 'DMSans',
                  ),
                  filled: true,
                  fillColor: Colors.black.withValues(alpha: 0.2),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        BorderSide(color: _light.withValues(alpha: 0.3)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        BorderSide(color: _light.withValues(alpha: 0.3)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: _light),
                  ),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.save, color: _card),
                    onPressed: _saveAIConfig,
                  ),
                ),
                onSubmitted: (_) => _saveAIConfig(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Your API key is stored locally and used for AI summarization and quiz generation.',
            style: TextStyle(
              color: _light.withValues(alpha: 0.6),
              fontFamily: 'DMSans',
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveAIConfig() async {
    final app = AppState.instance;
    app.aiApiKey = _apiKeyController.text.trim();
    app.aiApiProvider = _apiProvider;
    await app.save();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('AI configuration saved'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Widget _buildStorageCard(double percent) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _dark.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _light.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Storage usage',
                style: TextStyle(
                  color: _light,
                  fontFamily: 'DMSans',
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${_usedGB.toStringAsFixed(1)} GB / ${_totalGB.toStringAsFixed(0)} GB',
                style: TextStyle(
                  color: _light.withValues(alpha: 0.8),
                  fontFamily: 'DMSans',
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: percent,
              minHeight: 8,
              backgroundColor: Colors.white24,
              valueColor: AlwaysStoppedAnimation<Color>(
                percent > 0.8 ? _badge : _card,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${(percent * 100).toStringAsFixed(0)}% used',
            style: TextStyle(
              color: _light.withValues(alpha: 0.7),
              fontFamily: 'DMSans',
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
