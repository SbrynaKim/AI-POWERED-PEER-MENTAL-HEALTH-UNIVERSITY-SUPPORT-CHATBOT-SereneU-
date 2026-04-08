import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_container.dart';
import '../services/database_service.dart';
import 'package:flutter_animate/flutter_animate.dart';

class AcademicGoalsScreen extends StatefulWidget {
  const AcademicGoalsScreen({super.key});

  @override
  State<AcademicGoalsScreen> createState() => _AcademicGoalsScreenState();
}

class _AcademicGoalsScreenState extends State<AcademicGoalsScreen> {
  final _dbService = DatabaseService();
  final _goalController = TextEditingController();

  void _addGoal() {
    if (_goalController.text.isNotEmpty) {
      _dbService.addAcademicGoal(_goalController.text.trim());
      _goalController.clear();
      Navigator.pop(context);
    }
  }

  void _showAddGoalDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Text("New Academic Goal", style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: _goalController,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: "e.g., Complete Math assignment",
            hintStyle: TextStyle(color: Colors.grey),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: _addGoal,
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor),
            child: const Text("Add", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Academic Goals'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _dbService.getAcademicGoals(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}", style: const TextStyle(color: Colors.red)));
          }
          
          if (!snapshot.hasData || snapshot.data?.docs.isEmpty == true) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.school_outlined, size: 64, color: Colors.grey[700]),
                  const SizedBox(height: 16),
                  Text("No goals set yet.", style: TextStyle(color: Colors.grey[500])),
                  const SizedBox(height: 8),
                  Text("Add your first goal to stay on track!", style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                ],
              ),
            );
          }

          final docs = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final isCompleted = data['isCompleted'] ?? false;
              
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                child: GlassContainer(
                  child: ListTile(
                    leading: IconButton(
                      icon: Icon(
                        isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
                        color: isCompleted ? AppTheme.successColor : Colors.grey,
                      ),
                      onPressed: () => _dbService.toggleAcademicGoal(doc.id, !isCompleted),
                    ),
                    title: Text(
                      data['task']?.toString() ?? '',
                      style: TextStyle(
                        decoration: isCompleted ? TextDecoration.lineThrough : null,
                        color: isCompleted ? Colors.grey : Colors.white,
                      ),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: AppTheme.dangerColor, size: 20),
                      onPressed: () => _dbService.deleteAcademicGoal(doc.id),
                    ),
                  ),
                ).animate().fadeIn().slideX(begin: 0.1, end: 0),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddGoalDialog,
        backgroundColor: AppTheme.primaryColor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
