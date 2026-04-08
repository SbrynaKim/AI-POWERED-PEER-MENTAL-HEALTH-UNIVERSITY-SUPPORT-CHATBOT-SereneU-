import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_container.dart';
import '../services/database_service.dart';
import 'package:flutter_animate/flutter_animate.dart';

class CrisisPlanScreen extends StatefulWidget {
  const CrisisPlanScreen({super.key});

  @override
  State<CrisisPlanScreen> createState() => _CrisisPlanScreenState();
}

class _CrisisPlanScreenState extends State<CrisisPlanScreen> {
  final _dbService = DatabaseService();
  final _contactController = TextEditingController();
  final _phoneController = TextEditingController();
  final _stepController = TextEditingController();
  
  bool _isSaving = false;

  Future<void> _savePlan(Map<String, dynamic> currentPlan) async {
    setState(() => _isSaving = true);
    try {
      await _dbService.saveCrisisPlan(currentPlan);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Crisis Plan saved successfully"), backgroundColor: AppTheme.successColor),
        );
      }
    } catch (e) {
       if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error saving plan: $e"), backgroundColor: AppTheme.dangerColor),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showAddContactDialog(Map<String, dynamic> currentPlan) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Text("Emergency Contact", style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _contactController,
              autofocus: true,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: "Name", labelStyle: TextStyle(color: Colors.grey)),
            ),
            TextField(
              controller: _phoneController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: "Phone Number", labelStyle: TextStyle(color: Colors.grey)),
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              if (_contactController.text.isNotEmpty && _phoneController.text.isNotEmpty) {
                List contacts = List.from(currentPlan['contacts'] ?? []);
                contacts.add({'name': _contactController.text.trim(), 'phone': _phoneController.text.trim()});
                currentPlan['contacts'] = contacts;
                _savePlan(currentPlan);
                _contactController.clear();
                _phoneController.clear();
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor),
            child: const Text("Add", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showAddStepDialog(Map<String, dynamic> currentPlan) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Text("Safe Action Step", style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: _stepController,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: "e.g., Take deep breaths for 5 minutes",
            hintStyle: TextStyle(color: Colors.grey),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              if (_stepController.text.isNotEmpty) {
                List steps = List.from(currentPlan['steps'] ?? []);
                steps.add(_stepController.text.trim());
                currentPlan['steps'] = steps;
                _savePlan(currentPlan);
                _stepController.clear();
                Navigator.pop(context);
              }
            },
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
        title: const Text('Crisis Plan'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _dbService.getStudentData(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}", style: const TextStyle(color: Colors.red)));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          
          final data = snapshot.data?.data() as Map<String, dynamic>? ?? {};
          final plan = data['crisisPlan'] as Map<String, dynamic>? ?? {'contacts': [], 'steps': []};
          final contacts = (plan['contacts'] as List?) ?? [];
          final steps = (plan['steps'] as List?) ?? [];

          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Text(
                "In case of emergency, follow your plan and reach out to your support system.",
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
              const SizedBox(height: 32),
              
              _buildSectionHeader("Emergency Contacts", () => _showAddContactDialog(Map.from(plan))),
              const SizedBox(height: 12),
              if (contacts.isEmpty)
                Text("No contacts added yet.", style: TextStyle(color: Colors.grey[700], fontSize: 12))
              else
                ...contacts.asMap().entries.map((e) => _buildContactCard(e.value as Map, Map.from(plan))
                  .animate(delay: (e.key * 100).ms).fadeIn().slideX(begin: 0.1, end: 0)),
              
              const SizedBox(height: 32),
              
              _buildSectionHeader("Coping Steps", () => _showAddStepDialog(Map.from(plan))),
              const SizedBox(height: 12),
               if (steps.isEmpty)
                Text("No coping steps added yet.", style: TextStyle(color: Colors.grey[700], fontSize: 12))
              else
                ...steps.asMap().entries.map((e) => _buildStepCard(e.value.toString(), e.key, Map.from(plan))
                  .animate(delay: (e.key * 100).ms).fadeIn().slideX(begin: 0.1, end: 0)),
              
              const SizedBox(height: 48),
              
              GlassContainer(
                color: AppTheme.dangerColor.withValues(alpha: 0.1),
                child: const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                       Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, color: AppTheme.dangerColor),
                          SizedBox(width: 8),
                          Text("Direct Help", style: TextStyle(color: AppTheme.dangerColor, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      SizedBox(height: 12),
                      Text(
                        "If you are in immediate danger, please call emergency services (999) or Malaysia Center One (+603-27806803 / +6017-6133039).",
                        style: TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title, VoidCallback onAdd) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        IconButton(
          icon: const Icon(Icons.add_circle_outline, color: AppTheme.primaryColor),
          onPressed: onAdd,
        ),
      ],
    );
  }

  Widget _buildContactCard(Map contact, Map<String, dynamic> currentPlan) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: GlassContainer(
        child: ListTile(
          leading: const CircleAvatar(
            backgroundColor: AppTheme.primaryColor,
            child: Icon(Icons.person, color: Colors.white, size: 20),
          ),
          title: Text(contact['name'] ?? ''),
          subtitle: Text(contact['phone'] ?? ''),
          trailing: IconButton(
            icon: const Icon(Icons.close, color: Colors.grey, size: 18),
            onPressed: () {
              List contacts = List.from(currentPlan['contacts']);
              contacts.removeWhere((c) => c['name'] == contact['name'] && c['phone'] == contact['phone']);
              currentPlan['contacts'] = contacts;
              _savePlan(currentPlan);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStepCard(String step, int index, Map<String, dynamic> currentPlan) {
     return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: GlassContainer(
        child: ListTile(
          leading: CircleAvatar(
            radius: 14,
            backgroundColor: Colors.white10,
            child: Text("${index + 1}", style: const TextStyle(fontSize: 12, color: Colors.white)),
          ),
          title: Text(step),
          trailing: IconButton(
            icon: const Icon(Icons.close, color: Colors.grey, size: 18),
            onPressed: () {
              List steps = List.from(currentPlan['steps']);
              steps.removeAt(index);
              currentPlan['steps'] = steps;
              _savePlan(currentPlan);
            },
          ),
        ),
      ),
    );
  }
}
