import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_container.dart';

class SupportInfoScreen extends StatefulWidget {
  final String title;
  final String content;
  final bool isReport;

  const SupportInfoScreen({
    super.key, 
    required this.title, 
    required this.content,
    this.isReport = false,
  });

  @override
  State<SupportInfoScreen> createState() => _SupportInfoScreenState();
}

class _SupportInfoScreenState extends State<SupportInfoScreen> {
  final TextEditingController _reportController = TextEditingController();

  @override
  void dispose() {
    _reportController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.isReport) ...[
              const Text("Tell us what happened:", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              GlassContainer(
                child: TextField(
                  controller: _reportController,
                  maxLines: 5,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: "Describe the issue...",
                    hintStyle: TextStyle(color: Colors.grey),
                    contentPadding: EdgeInsets.all(16),
                    border: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (_reportController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Please describe the issue before submitting."), 
                          backgroundColor: AppTheme.dangerColor,
                        ),
                      );
                      return;
                    }

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Report submitted. Thank you!"), backgroundColor: AppTheme.successColor),
                    );
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text(
                    "Submit Report",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ] else 
              Text(
                widget.content,
                style: const TextStyle(color: Colors.grey, fontSize: 14, height: 1.6),
              ),
          ],
        ),
      ),
    );
  }
}

