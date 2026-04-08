import 'package:flutter/material.dart';
import '../widgets/glass_container.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SelfCareScreen extends StatefulWidget {
  const SelfCareScreen({super.key});

  @override
  State<SelfCareScreen> createState() => _SelfCareScreenState();
}

class _SelfCareScreenState extends State<SelfCareScreen> with SingleTickerProviderStateMixin {
  String _activeTab = 'breathing';
  late AnimationController _controller;
  final _journalController = TextEditingController();
  final DatabaseService _dbService = DatabaseService();
  bool _isSaving = false;
  bool _showJournalHistory = false;
  
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
       duration: const Duration(seconds: 12), // 4 in, 4 hold, 4 out
       vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args != null && args is String) {
      _activeTab = args;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Self-Care Center'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Material( // Wrap with Material for switchers
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildTabButton('Breathing', Icons.air, 'breathing'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildTabButton('Journaling', Icons.book, 'journal'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _activeTab == 'breathing' 
                      ? _buildBreathingExercise() 
                      : _buildJournaling(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabButton(String label, IconData icon, String key) {
    final isActive = _activeTab == key;
    return GestureDetector(
      onTap: () => setState(() => _activeTab = key),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isActive ? AppTheme.primaryColor : AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(
              label, 
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBreathingExercise() {
    return GlassContainer(
      key: const ValueKey('breathing'),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              '4-4-4 Box Breathing',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Follow the circle. Inhale... Hold... Exhale...',
              style: TextStyle(color: Colors.grey[400]),
            ),
            const SizedBox(height: 48),
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                // 0-0.33: Inhale (Grow)
                // 0.33-0.66: Hold (Stay)
                // 0.66-1.0: Exhale (Shrink)
                double scale = 1.0;
                String text = "Inhale";
                
                if (_controller.value <= 0.33) {
                    final t = _controller.value / 0.33;
                    scale = 1.0 + (0.5 * t);
                    text = "Inhale";
                } else if (_controller.value <= 0.66) {
                    scale = 1.5;
                     text = "Hold";
                } else {
                    final t = (_controller.value - 0.66) / 0.34;
                    scale = 1.5 - (0.5 * t);
                     text = "Exhale";
                }

                return Column(
                  children: [
                      Transform.scale(
                        scale: scale,
                        child: Container(
                          width: 150,
                          height: 150,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [AppTheme.primaryColor, AppTheme.accentColor],
                            ),
                            boxShadow: [
                                BoxShadow(
                                    color: AppTheme.primaryColor.withValues(alpha: 0.5),
                                    blurRadius: 30 * scale,
                                    spreadRadius: 10,
                                )
                            ],
                          ),
                          child: Center(
                            child: Container(
                                width: 140, height: 140,
                                decoration: const BoxDecoration(
                                    color: AppTheme.surfaceColor,
                                    shape: BoxShape.circle
                                ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 40),
                      Text(
                          text,
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 2),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJournaling() {
    return GlassContainer(
      key: const ValueKey('journal'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
            Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                    const Text(
                      'Daily Reflection',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                        icon: Icon(_showJournalHistory ? Icons.edit_note : Icons.history, color: AppTheme.primaryColor),
                        onPressed: () => setState(() => _showJournalHistory = !_showJournalHistory),
                        tooltip: _showJournalHistory ? "Write Entry" : "View History",
                    ),
                ],
            ),
            const SizedBox(height: 8),
            Text(
              _showJournalHistory 
                  ? 'Revisiting your past thoughts and growth.'
                  : 'Write down your thoughts. This is a private space for you.',
              style: TextStyle(color: Colors.grey[400]),
            ),
            const SizedBox(height: 24),
            Expanded(
                child: _showJournalHistory ? _buildJournalHistoryList() : TextField(
                    controller: _journalController,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                        filled: true,
                        fillColor: AppTheme.bgColor,
                        hintText: "What's on your mind today?",
                        hintStyle: const TextStyle(color: Colors.grey),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                        ),
                         contentPadding: const EdgeInsets.all(16),
                    ),
                ),
            ),
            const SizedBox(height: 16),
            if (!_showJournalHistory) ElevatedButton(
                onPressed: _isSaving ? null : () async {
                  if (_journalController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please write something before saving.'),
                        backgroundColor: AppTheme.dangerColor,
                      ),
                    );
                    return;
                  }
                  
                  setState(() => _isSaving = true);
                  await _dbService.saveJournalEntry(_journalController.text.trim());
                  setState(() => _isSaving = false);
                  
                  _journalController.clear();
                  
                  if (!mounted) return;
                  FocusScope.of(context).unfocus(); 
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Journal entry saved successfully!'),
                      backgroundColor: AppTheme.successColor,
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isSaving 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Save Entry'),
            ),
        ],
      ),
    );
  }

  Widget _buildJournalHistoryList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _dbService.getJournalHistory(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}", style: const TextStyle(color: Colors.red)));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return const Center(child: Text("No entries found yet.", style: TextStyle(color: Colors.grey)));

        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            final timestamp = data['timestamp'] as Timestamp?;
            final dateStr = timestamp != null 
                ? "${timestamp.toDate().day}/${timestamp.toDate().month}/${timestamp.toDate().year}"
                : "Just Now";

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.bgColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(dateStr, style: const TextStyle(color: AppTheme.primaryColor, fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(data['content'] ?? '', style: const TextStyle(color: Colors.white70, fontSize: 14)),
                ],
              ),
            );
          },
        );
      },
    );
  }
}


