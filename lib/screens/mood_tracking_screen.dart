import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../widgets/glass_container.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MoodTrackingScreen extends StatefulWidget {
  const MoodTrackingScreen({super.key});

  @override
  State<MoodTrackingScreen> createState() => _MoodTrackingScreenState();
}

class _MoodTrackingScreenState extends State<MoodTrackingScreen> {
  final DatabaseService _dbService = DatabaseService();
  final TextEditingController _noteController = TextEditingController();
  String? _selectedMood;

  final List<Map<String, dynamic>> _moods = [
    {'label': 'Great', 'icon': Icons.sentiment_very_satisfied, 'color': Colors.amber, 'value': 5},
    {'label': 'Good', 'icon': Icons.sentiment_satisfied, 'color': Colors.lightGreen, 'value': 4},
    {'label': 'Okay', 'icon': Icons.sentiment_neutral, 'color': Colors.blue, 'value': 3},
    {'label': 'Anxious', 'icon': Icons.mood_bad, 'color': Colors.orange, 'value': 2},
    {'label': 'Sad', 'icon': Icons.sentiment_very_dissatisfied, 'color': Colors.red, 'value': 1},
  ];

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _saveMood() async {
    if (_selectedMood == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a mood first.')),
      );
      return;
    }

    final moodData = _moods.firstWhere(
      (m) => m['label'].toString().toLowerCase() == _selectedMood!.toLowerCase(),
      orElse: () => _moods[2],
    );
    
    try {
      await _dbService.saveMood(
        moodData['value'] as int,
        moodData['label'] as String,
        _noteController.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mood saved successfully!'),
          backgroundColor: AppTheme.successColor,
        ),
      );
      
      setState(() {
        _selectedMood = null;
        _noteController.clear();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save mood: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(
        title: const Text('Mood Tracker'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'How are you feeling?',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              "Track your mood to understand your patterns.",
              style: TextStyle(color: Colors.grey[400]),
            ),
            const SizedBox(height: 24),
            
            // Mood Selector
            SizedBox(
              height: 100,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _moods.length,
                separatorBuilder: (ctx, i) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final mood = _moods[index];
                  final isSelected = _selectedMood == mood['label'];
                  return GestureDetector(
                    onTap: () => setState(() => _selectedMood = mood['label']),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected 
                            ? (mood['color'] as Color).withValues(alpha: 0.2) 
                            : AppTheme.surfaceColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected 
                              ? (mood['color'] as Color) 
                              : Colors.white.withValues(alpha: 0.1),
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(mood['icon'] as IconData, color: mood['color'], size: 32),
                          const SizedBox(height: 8),
                          Text(
                            mood['label'],
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected ? Colors.white : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Note Input
            TextField(
              controller: _noteController,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Review your day (optional)...",
                hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                filled: true,
                fillColor: AppTheme.surfaceColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _saveMood,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text('Log Mood'),
              ),
            ),
            
            const SizedBox(height: 48),
            
            const Text(
              'Weekly Overview',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 16),
            
            // Chart Section
            StreamBuilder<QuerySnapshot>(
              stream: _dbService.getMyMoodHistory(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}", style: const TextStyle(color: Colors.red, fontSize: 10)));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                
                // Sort in memory to avoid Firebase Index requirement
                final allDocs = snapshot.data!.docs.toList();
                allDocs.sort((a, b) {
                  final aTime = (a.data() as Map)['timestamp'] as Timestamp?;
                  final bTime = (b.data() as Map)['timestamp'] as Timestamp?;
                  if (aTime == null) return -1;
                  if (bTime == null) return 1;
                  return bTime.compareTo(aTime); // Descending (most recent first)
                });

                // We want the most recent 7 docs, ordered from oldest to newest for the chart
                final recentDocs = allDocs.length > 7 ? allDocs.sublist(0, 7) : allDocs;
                final chronologicalDocs = recentDocs.reversed.toList();
                
                List<BarChartGroupData> groups = [];
                for (int i = 0; i < 7; i++) {
                  double val = 3;
                  Color barColor = Colors.blue;
                  if (i < chronologicalDocs.length) {
                    final data = chronologicalDocs[i].data() as Map<String, dynamic>;
                    val = (data['value'] as num?)?.toDouble() ?? 3.0;
                    final moodLabel = data['label'] ?? "Okay";
                    final moodRef = _moods.firstWhere(
                      (m) => m['label'].toString().toLowerCase() == moodLabel.toString().toLowerCase(),
                      orElse: () => _moods[2]
                    );
                    barColor = moodRef['color'] as Color;
                  }
                  groups.add(
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: val,
                          color: barColor,
                          width: 14,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    ),
                  );
                }

                return GlassContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Recent History',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 200,
                        child: BarChart(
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
                                        padding: const EdgeInsets.only(top: 8.0),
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
                            minY: 0,
                            maxY: 6,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }
            ),
            
            const SizedBox(height: 32),
            
            const Text('Recent Entries', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
            const SizedBox(height: 12),
            StreamBuilder<QuerySnapshot>(
              stream: _dbService.getMyMoodHistory(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox();
                // Sort in memory
                final docs = snapshot.data!.docs.toList();
                docs.sort((a, b) {
                  final aTime = (a.data() as Map)['timestamp'] as Timestamp?;
                  final bTime = (b.data() as Map)['timestamp'] as Timestamp?;
                  if (aTime == null) return -1;
                  if (bTime == null) return 1;
                  return bTime.compareTo(aTime); // Descending
                });

                if (docs.isEmpty) return const Text("No logs yet. Start tracking!", style: TextStyle(color: Colors.grey));
                
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final timestamp = data['timestamp'] as Timestamp?;
                    final dateStr = timestamp != null 
                        ? "${timestamp.toDate().day}/${timestamp.toDate().month} ${timestamp.toDate().hour}:${timestamp.toDate().minute.toString().padLeft(2, '0')}"
                        : "Processing...";
                    
                    final moodLabel = data['label'] ?? "Okay";
                    final moodRef = _moods.firstWhere(
                      (m) => m['label'].toString().toLowerCase() == moodLabel.toString().toLowerCase(),
                      orElse: () => _moods[2]
                    );

                    return _buildMoodHistoryItem(
                      dateStr, 
                      moodLabel, 
                      moodRef['icon'] as IconData, 
                      moodRef['color'] as Color, 
                      data['note']
                    );
                  },
                );
              }
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMoodHistoryItem(String date, String mood, IconData icon, Color color, String? note) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(mood, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    Text(date, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
                if (note != null && note.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(note, style: TextStyle(color: Colors.grey[400], fontSize: 13)),
                ]
              ],
            ),
          ),
        ],
      ),
    );
  }
}
