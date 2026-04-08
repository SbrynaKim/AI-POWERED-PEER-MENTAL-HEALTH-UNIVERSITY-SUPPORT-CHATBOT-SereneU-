import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/glass_container.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart';
import '../utils/image_helper.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _dbService = DatabaseService();
  String? _selectedMood;
  int _selectedIndex = 0;

  void _onItemTapped(int index) async {
    if (index == 0) return;

    setState(() {
      _selectedIndex = index;
    });

    if (index == 1) {
      await Navigator.pushNamed(context, '/chat');
    } else if (index == 2) {
      await Navigator.pushNamed(context, '/self-care');
    }

    if (mounted) {
      setState(() {
        _selectedIndex = 0;
      });
    }
  }

  Future<void> _saveSelectedMood(String label, int value) async {
    setState(() => _selectedMood = label.toLowerCase());
    try {
      await _dbService.saveMood(value, label, null);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Logged feeling $label. You're doing great!"),
            backgroundColor: AppTheme.successColor,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to log mood: $e"), backgroundColor: AppTheme.dangerColor),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: BottomNavigationBar(
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_outline), label: 'Chat'),
          BottomNavigationBarItem(icon: Icon(Icons.favorite_outline), label: 'Self-Care'),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: AppTheme.primaryColor,
        unselectedItemColor: Colors.grey,
        backgroundColor: AppTheme.surfaceColor,
        onTap: _onItemTapped,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StreamBuilder<DocumentSnapshot>(
                stream: _dbService.getStudentData(),
                builder: (context, snapshot) {
                  final data = snapshot.data?.data() as Map<String, dynamic>?;
                  final String name = data?['name'] ?? FirebaseAuth.instance.currentUser?.displayName ?? 'Student';
                  final String? photoUrl = data?['photoUrl'];

                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Be kind to yourself,\n$name',
                          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, height: 1.2),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pushNamed(context, '/profile'),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppTheme.primaryColor, width: 2),
                          ),
                          child: CircleAvatar(
                            radius: 20,
                            backgroundColor: AppTheme.surfaceColor,
                            backgroundImage: (photoUrl != null && photoUrl.isNotEmpty) ? getImageProvider(photoUrl) : null,
                            child: (photoUrl == null || photoUrl.isEmpty)
                                ? Text(
                                    name.isNotEmpty ? name[0].toUpperCase() : 'S',
                                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ],
                  );
                }
              ),
              Text(
                "Let's prioritize your mental wellness today.",
                style: TextStyle(color: Colors.grey[400]),
              ),
              const SizedBox(height: 32),

              const Text(
                'How are you feeling right now?',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildMoodButton('Great', Icons.sentiment_very_satisfied, Colors.amber, 'Great', 5),
                    _buildMoodButton('Good', Icons.sentiment_satisfied, Colors.lightGreen, 'Good', 4),
                    _buildMoodButton('Okay', Icons.sentiment_neutral, Colors.blue, 'Okay', 3),
                    _buildMoodButton('Anxious', Icons.sentiment_dissatisfied, Colors.orange, 'Anxious', 2),
                    _buildMoodButton('Sad', Icons.sentiment_very_dissatisfied, Colors.red, 'Sad', 1),
                    // Add a "More" or "Stats" button that explicitly opens the full tracker
                    GestureDetector(
                      onTap: () => Navigator.pushNamed(context, '/mood-tracking'),
                      child: Container(
                        height: 80,
                        width: 80,
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.bar_chart, color: Colors.white70, size: 32),
                            SizedBox(height: 8),
                            Text('Stats', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white70)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 32),
              
              GlassContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.trending_up, color: AppTheme.accentColor),
                        const SizedBox(width: 8),
                        const Text('Mood Trends', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const Spacer(),
                        GestureDetector(
                          onTap: () => Navigator.pushNamed(context, '/mood-tracking'),
                          child: const Text('View Details >', style: TextStyle(color: AppTheme.primaryColor, fontSize: 12, fontWeight: FontWeight.bold))
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 150,
                      child: StreamBuilder<QuerySnapshot>(
                        stream: _dbService.getMyMoodHistory(),
                        builder: (context, snapshot) {
                          if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}", style: const TextStyle(color: Colors.red, fontSize: 10)));
                          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                          
                          // Sort in memory to avoid Firebase Index requirement
                          final docs = snapshot.data!.docs.toList();
                          docs.sort((a, b) {
                            final aTime = (a.data() as Map)['timestamp'] as Timestamp?;
                            final bTime = (b.data() as Map)['timestamp'] as Timestamp?;
                            if (aTime == null) return -1;
                            if (bTime == null) return 1;
                            return bTime.compareTo(aTime); // Descending
                          });

                          List<BarChartGroupData> groups = [];
                          final reversedDocs = docs; 
                          for (int i = 0; i < 7; i++) {
                            double val = 0;
                            if (i < reversedDocs.length) {
                              final data = reversedDocs[i].data() as Map<String, dynamic>;
                              val = (data['value'] as num?)?.toDouble() ?? 0.0;
                            }
                            // we want to add them such that 0 is oldest (left) and 6 is newest (right)
                            // reversedDocs[0] is newest. So reversedDocs[0] should be at index 6.
                            groups.add(_makeGroupData(6 - i, val, val > 3 ? AppTheme.primaryColor : (val > 1 ? AppTheme.accentColor : AppTheme.dangerColor)));
                          }

                          // Sort by x to ensure correct order
                          groups.sort((a, b) => a.x.compareTo(b.x));

                          return BarChart(
                            BarChartData(
                              gridData: FlGridData(show: false),
                              titlesData: FlTitlesData(
                                leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (val, meta) {
                                      const days = ['D1', 'D2', 'D3', 'D4', 'D5', 'D6', 'Now'];
                                      if (val.toInt() >= 0 && val.toInt() < days.length) {
                                        return Padding(
                                          padding: const EdgeInsets.only(top: 8),
                                          child: Text(days[val.toInt()], style: const TextStyle(fontSize: 10, color: Colors.grey)),
                                        );
                                      }
                                      return const SizedBox();
                                    }
                                  )
                                )
                              ),
                              borderData: FlBorderData(show: false),
                              barGroups: groups,
                            ),
                          );
                        }
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                "Today's Focus",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              _buildRecommendationCard('Breathing Exercise', '5 mins • Stress Relief', Icons.air, AppTheme.successColor, () {
                Navigator.pushNamed(context, '/self-care', arguments: 'breathing');
              }),
              const SizedBox(height: 12),
              _buildRecommendationCard('Evening Reflection', 'Journaling • 10 mins', Icons.edit, AppTheme.primaryColor, () {
                Navigator.pushNamed(context, '/self-care', arguments: 'journal');
              }),
            ],
          ),
        ),
      ),
    );
  }
  
  BarChartGroupData _makeGroupData(int x, double y, Color color) {
    return BarChartGroupData(
      x: x, 
      barRods: [BarChartRodData(toY: y, color: color, width: 14, borderRadius: BorderRadius.circular(4))]
    );
  }

  Widget _buildMoodButton(String label, IconData icon, Color color, String value, int score) {
    final isSelected = _selectedMood == value;
    return GestureDetector(
      onTap: () => _saveSelectedMood(label, score),
          child: Container(
              width: 80,
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: isSelected ? color.withValues(alpha: 0.1) : AppTheme.surfaceColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isSelected ? color : Colors.white.withValues(alpha: 0.1), width: isSelected ? 2 : 1),
              ),
              child: Column(
                  children: [
                      Icon(icon, color: color, size: 32),
                      const SizedBox(height: 8),
                      Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
              ),
          ),
      );
  }

  Widget _buildRecommendationCard(String title, String subtitle, IconData icon, Color color, VoidCallback onTap) {
      return GestureDetector(
          onTap: onTap,
          child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: Row(
                  children: [
                      Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                          ),
                          child: Icon(icon, color: color, size: 20),
                      ),
                      const SizedBox(width: 16),
                      Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                              Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          ],
                      ),
                       const Spacer(),
                       const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                  ],
              ),
          ),
      );
  }
}
