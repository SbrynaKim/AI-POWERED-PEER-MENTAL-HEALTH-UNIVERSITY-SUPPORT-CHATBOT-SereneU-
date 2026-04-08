import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_container.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_service.dart';
import '../utils/image_helper.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _dbService = DatabaseService();

  String _getMoodLabel(double score) {
    if (score == 0) return 'No Data';
    if (score >= 4.5) return 'Radiant';
    if (score >= 3.5) return 'Good';
    if (score >= 2.5) return 'Stable';
    if (score >= 1.5) return 'Down';
    return 'Critical';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    
    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('My Profile'),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: const Center(child: Text('Not logged in', style: TextStyle(color: Colors.white))),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _dbService.getStudentData(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error loading profile: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor));
          }
          final data = snapshot.data?.data() as Map<String, dynamic>?;
          final String name = data?['name'] ?? user.displayName ?? 'Student';
          final String? photoUrl = data?['photoUrl'] ?? user.photoURL;
          final String id = data?['studentId'] ?? '---';
          
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                  backgroundImage: (photoUrl != null && photoUrl.isNotEmpty) ? getImageProvider(photoUrl) : null,
                  child: (photoUrl == null || photoUrl.isEmpty) 
                    ? Text(
                        name.isNotEmpty ? name[0].toUpperCase() : 'S',
                        style: const TextStyle(fontSize: 40, color: Colors.white, fontWeight: FontWeight.bold),
                      )
                    : null,
                ),
                const SizedBox(height: 16),
                Text(
                  name,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                Text(
                  user.email ?? 'student@uptm.edu.my',
                  style: TextStyle(color: Colors.grey[400]),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    "ID: $id",
                    style: const TextStyle(color: AppTheme.primaryColor, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
                
                const SizedBox(height: 32),
                
                // Detailed Info sections
                if (data?['faculty'] != null || data?['phone'] != null)
                  _buildDetailedInfoSection(data!),

                const SizedBox(height: 24),
                GlassContainer(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        FutureBuilder<int>(
                          future: _dbService.getMyStreak(),
                          builder: (context, snap) {
                            final streak = snap.data ?? 0;
                            return _buildStatRow(Icons.local_fire_department, 'Streak', '$streak Days', Colors.orange);
                          }
                        ),
                        const Divider(color: Colors.white24, height: 32),
                        FutureBuilder<int>(
                          future: _dbService.getMySessionsCount(),
                          builder: (context, snap) {
                            final count = snap.data ?? 0;
                            return _buildStatRow(Icons.check_circle, 'Sessions', '$count Completed', AppTheme.successColor);
                          }
                        ),
                        const Divider(color: Colors.white24, height: 32),
                        StreamBuilder<double>(
                          stream: _dbService.getMyMoodAverage(),
                          builder: (context, moodSnap) {
                            final avg = moodSnap.data ?? 0.0;
                            return _buildStatRow(Icons.mood, 'Avg Mood', _getMoodLabel(avg), AppTheme.primaryColor);
                          }
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _buildActionTile(context, 'Edit Profile', Icons.person_outline),
                _buildActionTile(context, 'Academic Goals', Icons.school_outlined),
                _buildActionTile(context, 'Crisis Plan', Icons.medical_services_outlined, color: AppTheme.dangerColor),
              ],
            ),
          );
        }
      ),
    );
  }

  Widget _buildDetailedInfoSection(Map<String, dynamic> data) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildInfoChip(Icons.business, data['faculty'] ?? 'N/A'),
            _buildInfoChip(Icons.phone, data['phone'] ?? 'N/A'),
          ],
        ),
        const SizedBox(height: 8),
         Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildInfoChip(Icons.book, data['course'] ?? 'Course not set'),
          ],
        ),
      ],
    );
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Flexible(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Colors.grey),
            const SizedBox(width: 6),
            Flexible(child: Text(text, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.grey))),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(IconData icon, String label, String value, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(width: 16),
        Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
        const Spacer(),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildActionTile(BuildContext context, String title, IconData icon, {Color? color}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 0),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: (color ?? Colors.white).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: color ?? Colors.white),
      ),
      title: Text(title, style: TextStyle(color: color ?? Colors.white, fontWeight: FontWeight.w500)),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
      onTap: () {
        if (title == 'Edit Profile') {
          Navigator.pushNamed(context, '/edit-profile');
        } else if (title == 'Academic Goals') {
          Navigator.pushNamed(context, '/academic-goals');
        } else if (title == 'Crisis Plan') {
          Navigator.pushNamed(context, '/crisis-plan');
        }
      },
    );
  }
}
