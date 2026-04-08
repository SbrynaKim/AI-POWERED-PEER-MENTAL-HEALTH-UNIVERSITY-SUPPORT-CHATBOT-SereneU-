import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart';

class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({super.key});

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  final _dbService = DatabaseService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Settings'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _dbService.getStudentData(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data?.data() as Map<String, dynamic>? ?? {};
          final settings = data['privacySettings'] as Map<String, dynamic>? ?? {
            'shareMoodWithCounselor': true,
            'shareAppUsage': false,
          };

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildSwitchTile(
                "Share Mood Data",
                "Allow counselors to see your anonymized mood trends to better support you.",
                settings['shareMoodWithCounselor'] ?? true,
                (val) {
                  settings['shareMoodWithCounselor'] = val;
                  _dbService.updatePrivacySettings(settings);
                },
              ),
              const Divider(color: Colors.white10),
              _buildSwitchTile(
                "App Usage Analytics",
                "Share how you use the app to help us improve the experience.",
                settings['shareAppUsage'] ?? false,
                (val) {
                  settings['shareAppUsage'] = val;
                  _dbService.updatePrivacySettings(settings);
                },
              ),
              const SizedBox(height: 32),
              const Text(
                "Your Data Rights",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _buildInfoRow(Icons.visibility_off, "Anonymization", "Your identity is protected in all counselor reports."),
              _buildInfoRow(Icons.delete_forever, "Account Deletion", "You can request to delete your data at any time."),
              _buildInfoRow(Icons.security, "Encryption", "All your chats and journals are encrypted at rest."),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSwitchTile(String title, String subtitle, bool value, Function(bool) onChanged) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 13)),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: AppTheme.primaryColor,
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String title, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.grey, size: 20),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(desc, style: const TextStyle(color: Colors.grey, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
