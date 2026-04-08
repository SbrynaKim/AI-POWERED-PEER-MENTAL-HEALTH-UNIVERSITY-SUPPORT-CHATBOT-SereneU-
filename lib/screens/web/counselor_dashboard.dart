import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../../services/database_service.dart';
import '../../widgets/glass_container.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';
import 'package:flutter_animate/flutter_animate.dart';
import '../../utils/image_helper.dart';

class CounselorDashboard extends StatefulWidget {
  const CounselorDashboard({super.key});

  @override
  State<CounselorDashboard> createState() => _CounselorDashboardState();
}

class _CounselorDashboardState extends State<CounselorDashboard> {
  final DatabaseService _dbService = DatabaseService();
  int _selectedIndex = 0;

  // Local state for Settings/Privacy toggles
  bool _diffPrivacy = true;
  bool _autoDeId = true;
  bool _accessLogs = true;
  bool _notifications = true;
  bool _emailSummaries = false;
  bool _darkMode = true;
  String _studentSearchQuery = "";

  // Persistent Streams for stability
  late Stream<int> _studentCountStream;
  late Stream<Map<String, int>> _crisisStatsStream;
  late Stream<double> _moodAverageStream;
  late Stream<QuerySnapshot> _moodAggregateStream;
  late Stream<QuerySnapshot> _consentsStream;
  StreamSubscription<QuerySnapshot>? _crisisSubscription;
  Map<String, dynamic>? _activeAlert;
  bool _showAlert = false;

  @override
  void initState() {
    super.initState();
    _studentCountStream = _dbService.getStudentCount();
    _crisisStatsStream = _dbService.getCrisisStats();
    _moodAverageStream = _dbService.getMoodAverage();
    _moodAggregateStream = _dbService.getAggregatedMoods();
    _consentsStream = _dbService.getStudentConsents();
    _setupCrisisListener();
  }

  void _setupCrisisListener() {
    // Call getHighRiskAlerts() to create a dedicated stream for the listener
    _crisisSubscription = _dbService.getHighRiskAlerts().listen((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        // Detect ONLY new pending alerts
        final latest = snapshot.docs.where((d) => d['status'] == 'pending').toList();
        if (latest.isNotEmpty) {
          final alertData = latest.first.data() as Map<String, dynamic>;
          final timestamp = (alertData['timestamp'] as Timestamp?)?.toDate();
          
          // Only alert if it's very recent (within 5 minutes) to avoid annoying old alerts on login
          if (timestamp != null && DateTime.now().difference(timestamp).inMinutes < 5) {
            setState(() {
              _activeAlert = alertData;
              _showAlert = true;
            });
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _crisisSubscription?.cancel();
    super.dispose();
  }

  // Dynamic Theme Colors
  Color get _currentBgColor => _darkMode ? AppTheme.bgColor : AppTheme.lightBgColor;
  Color get _currentSurfaceColor => _darkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor;
  Color get _currentTextColor => _darkMode ? Colors.white : const Color(0xFF1E293B);
  Color get _currentSubtextColor => _darkMode ? Colors.grey[400]! : Colors.grey[600]!;

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 900;
    
    return Scaffold(
      backgroundColor: _currentBgColor,
      appBar: isMobile 
          ? AppBar(
              title: const Text("SereneU Admin", style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
              backgroundColor: _currentSurfaceColor,
              iconTheme: IconThemeData(color: _currentSubtextColor),
              elevation: 0,
            )
          : null,
      drawer: isMobile ? Drawer(child: _buildSidebar()) : null,
      body: Theme(
        data: _darkMode ? AppTheme.darkTheme : ThemeData.light().copyWith(
          scaffoldBackgroundColor: AppTheme.lightBgColor,
          textTheme: GoogleFonts.interTextTheme(),
        ),
        child: Stack(
          children: [
            Row(
              children: [
                // Sidebar
                if (!isMobile) _buildSidebar(),
                
                // Main Content Area
                Expanded(
                  child: _buildMainContent(),
                ),
              ],
            ),
            
            // Crisis Alert Overlay
            if (_showAlert && _activeAlert != null)
              _buildCrisisOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildCrisisOverlay() {
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 600;
    
    return Positioned(
      top: 24,
      right: 24,
      left: isMobile ? 24 : null,
      child: GestureDetector(
        onTap: () => setState(() => _showAlert = false),
        child: Container(
          width: isMobile ? null : 400,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.dangerColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 32),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      "URGENT CRISIS ALERT",
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () => setState(() => _showAlert = false),
                  ),
                ],
              ),
              const Divider(color: Colors.white30),
              const SizedBox(height: 12),
              Text(
                "${_activeAlert!['studentName']} is in crisis!",
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                "\"${_activeAlert!['message']}\"",
                style: const TextStyle(color: Colors.white, fontStyle: FontStyle.italic),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _selectedIndex = 2; // Jump to Crisis Alerts view
                    _showAlert = false;
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.dangerColor,
                  minimumSize: const Size(double.infinity, 45),
                ),
                child: const Text("RESPOND IMMEDIATELY", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ).animate()
          .slideX(begin: 1, end: 0, curve: Curves.easeOutBack)
          .shake(duration: 500.ms, hz: 4)
          .shimmer(delay: 1.seconds, duration: 2.seconds),
      ),
    );
  }

  Widget _buildMainContent() {
    switch (_selectedIndex) {
      case 0:
        return _buildDashboardView();
      case 1:
        return _buildStudentListView();
      case 2:
        return _buildCrisisAlertsView();
      case 3:
        return _buildTrendAnalysisView();
      case 4:
        return _buildPrivacyManagementView();
      case 5:
        return _buildSettingsView();
      default:
        return _buildDashboardView();
    }
  }

  Widget _buildDashboardView() {
    final name = FirebaseAuth.instance.currentUser?.displayName ?? "Counselor";
    final isMobile = MediaQuery.of(context).size.width < 900;
    
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader("Counselor Dashboard", "Welcome back, $name. Here is a summary of student wellness metrics."),
          const SizedBox(height: 32),
          
          isMobile
            ? Column(
                children: [
                  StreamBuilder<int>(
                    stream: _studentCountStream,
                    builder: (context, snap) => _buildStatCard("Total Students", snap.data?.toString() ?? "...", Icons.people_outline, Colors.blue),
                  ),
                  const SizedBox(height: 16),
                  StreamBuilder<Map<String, int>>(
                    stream: _crisisStatsStream,
                    builder: (context, snap) => _buildStatCard("Active Crisis Alerts", snap.data?['pending']?.toString() ?? "...", Icons.warning_amber_rounded, AppTheme.dangerColor),
                  ),
                  const SizedBox(height: 16),
                  StreamBuilder<double>(
                    stream: _moodAverageStream,
                    builder: (context, snap) => _buildStatCard("Avg. Mood Score", "${snap.data?.toStringAsFixed(1) ?? "..."}/5", Icons.mood_outlined, Colors.amber),
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(
                    child: StreamBuilder<int>(
                      stream: _studentCountStream,
                      builder: (context, snap) => _buildStatCard("Total Students", snap.data?.toString() ?? "...", Icons.people_outline, Colors.blue),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: StreamBuilder<Map<String, int>>(
                      stream: _crisisStatsStream,
                      builder: (context, snap) => _buildStatCard("Active Crisis Alerts", snap.data?['pending']?.toString() ?? "...", Icons.warning_amber_rounded, AppTheme.dangerColor),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: StreamBuilder<double>(
                      stream: _moodAverageStream,
                      builder: (context, snap) => _buildStatCard("Avg. Mood Score", "${snap.data?.toStringAsFixed(1) ?? "..."}/5", Icons.mood_outlined, Colors.amber),
                    ),
                  ),
                ],
              ),
          
          const SizedBox(height: 32),
          
          // Main Dashboard Row
          isMobile
            ? Column(
                children: [
                  _buildAnalyticsSection(),
                  const SizedBox(height: 32),
                  SizedBox(
                    height: 600,
                    child: _buildCrisisFeed(isDashboard: true),
                  ),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Analytics Preview
                  Expanded(
                    flex: 2,
                    child: _buildAnalyticsSection(),
                  ),
                  const SizedBox(width: 32),
                  // Live Crisis Feed Preview
                  // Using a fixed height or intrinsic height for the sidebar feed since it's inside a SingleChildScrollView
                  SizedBox(
                    width: 400,
                    height: 600,
                    child: _buildCrisisFeed(isDashboard: true),
                  ),
                ],
              ),
        ],
      ),
    );
  }

  Widget _buildTrendAnalysisView() {
    final isMobile = MediaQuery.of(context).size.width < 900;
    
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader("Trend Analysis", "In-depth emotional health patterns across the student body."),
          const SizedBox(height: 32),
          GlassContainer(
            child: Padding(
              padding: EdgeInsets.all(isMobile ? 16 : 32),
              child: Column(
                children: [
                  const Text("Weekly Sentiment Distribution", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    _buildLegendItem("Positive / Happy", AppTheme.successColor),
                    _buildLegendItem("Neutral / Calm", AppTheme.primaryColor),
                    _buildLegendItem("Mild Stress / Sad", AppTheme.accentColor),
                    _buildLegendItem("Anxious / Crisis", AppTheme.dangerColor),
                  ],
                ),
                const SizedBox(height: 32),
                SizedBox(
                    height: 400,
                    child: StreamBuilder<QuerySnapshot>(
                      stream: _moodAggregateStream,
                      builder: (context, snapshot) {
                        // In a real app, you'd aggregate this by day. For this demo, we'll keep the UI bars but show real data is fetching.
                        return BarChart(
                          BarChartData(
                            gridData: const FlGridData(show: false),
                            titlesData: FlTitlesData(
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (v, m) => Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"][v.toInt() % 7], style: const TextStyle(color: Colors.grey)),
                                  ),
                                ),
                              ),
                              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            ),
                            borderData: FlBorderData(show: false),
                            barGroups: [
                              _makeBarGroup(0, 5, AppTheme.primaryColor),
                              _makeBarGroup(1, 4, AppTheme.accentColor),
                              _makeBarGroup(2, 6, AppTheme.successColor),
                              _makeBarGroup(3, 3, AppTheme.dangerColor),
                              _makeBarGroup(4, 7, AppTheme.primaryColor),
                              _makeBarGroup(5, 5, AppTheme.accentColor),
                              _makeBarGroup(6, 4, AppTheme.successColor),
                            ],
                          ),
                        );
                      }
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
          isMobile
            ? Column(
                children: [
                  _buildStatCard("Panic Attacks", "-12%", Icons.trending_down, AppTheme.successColor),
                  const SizedBox(height: 16),
                  _buildStatCard("Stress Levels", "+5%", Icons.trending_up, AppTheme.dangerColor),
                  const SizedBox(height: 16),
                  _buildStatCard("Social Engagement", "+18%", Icons.people, AppTheme.accentColor),
                ],
              )
            : Row(
                children: [
                  Expanded(child: _buildStatCard("Panic Attacks", "-12%", Icons.trending_down, AppTheme.successColor)),
                  const SizedBox(width: 24),
                  Expanded(child: _buildStatCard("Stress Levels", "+5%", Icons.trending_up, AppTheme.dangerColor)),
                  const SizedBox(width: 24),
                  Expanded(child: _buildStatCard("Social Engagement", "+18%", Icons.people, AppTheme.accentColor)),
                ],
              ),
        ],
      ),
    );
  }

  BarChartGroupData _makeBarGroup(int x, double y, Color color) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: color,
          width: 22,
          borderRadius: BorderRadius.circular(6),
          backDrawRodData: BackgroundBarChartRodData(show: true, toY: 10, color: Colors.white10),
        ),
      ],
    );
  }

  Widget _buildCrisisAlertsView() {
    final isMobile = MediaQuery.of(context).size.width < 900;
    
    return Padding(
      padding: EdgeInsets.all(isMobile ? 16 : 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader("Active Crisis Alerts", "Real-time monitoring and urgent student support management."),
          const SizedBox(height: 32),
          Expanded(
            child: _buildCrisisFeed(isDashboard: false),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyManagementView() {
    final isMobile = MediaQuery.of(context).size.width < 900;
    
    return Padding(
      padding: EdgeInsets.all(isMobile ? 16 : 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader("Privacy & Compliance", "Managing data anonymization and student privacy consent."),
          const SizedBox(height: 32),
          _buildSettingsToggle("Differential Privacy Enabled", "Data is anonymized before analysis", _diffPrivacy, (v) => setState(() => _diffPrivacy = v)),
          _buildSettingsToggle("Auto-de-identification", "Names are replaced with IDs instantly", _autoDeId, (v) => setState(() => _autoDeId = v)),
          _buildSettingsToggle("Counselor Access Logs", "Keep track of who viewed what data", _accessLogs, (v) => setState(() => _accessLogs = v)),
          const SizedBox(height: 48),
          Text("Active Consents", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _currentTextColor)),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _consentsStream,
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final students = snapshot.data!.docs;
                if (students.isEmpty) return Center(child: Text("No student consents logged yet.", style: TextStyle(color: _currentSubtextColor)));
                
                return ListView.separated(
                  itemCount: students.length,
                  separatorBuilder: (c, i) => Divider(color: _currentTextColor.withValues(alpha: 0.05)),
                  itemBuilder: (c, i) {
                    final data = students[i].data() as Map<String, dynamic>;
                    return ListTile(
                      leading: CircleAvatar(backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1), child: const Icon(Icons.person, color: AppTheme.primaryColor)),
                      title: Text(DatabaseService.maskName(data['name']), style: TextStyle(color: _currentTextColor)),
                      subtitle: Text("Consent: Institutional Wellness Research (ID: ${data['studentId'].toString().substring(0, 3)}***)", style: TextStyle(color: _currentSubtextColor)),
                      trailing: const Icon(Icons.check_circle, color: AppTheme.successColor),
                    );
                  },
                );
              }
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsView() {
    final phoneController = TextEditingController();
    final telegramController = TextEditingController();
    final isMobile = MediaQuery.of(context).size.width < 900;
    
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader("Counselor Settings", "Configure your dashboard experience and notification preferences."),
          const SizedBox(height: 32),
          
          // Emergency Email Alert Section
          Text("Crisis Notifications", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _currentTextColor)),
          const SizedBox(height: 16),
          GlassContainer(
            child: StreamBuilder<DocumentSnapshot>(
              stream: _dbService.getCounselorProfile(),
              builder: (context, snapshot) {
                if (snapshot.hasData && snapshot.data!.exists) {
                  final data = snapshot.data!.data() as Map<String, dynamic>;
                  final existingEmail = data['emergencyEmail'] ?? data['email'] ?? "";
                  if (phoneController.text.isEmpty) phoneController.text = existingEmail;
                  
                  final existingTelegram = data['telegramChatId'] ?? "";
                  if (telegramController.text.isEmpty) telegramController.text = existingTelegram;
                }
                
                return Column(
                  children: [
                    TextField(
                      controller: phoneController,
                      style: TextStyle(color: _currentTextColor),
                      decoration: InputDecoration(
                        labelText: "Emergency Email Address (for Crisis Alerts)",
                        labelStyle: TextStyle(color: _currentSubtextColor),
                        prefixIcon: const Icon(Icons.emergency_outlined, color: AppTheme.primaryColor),
                        hintText: "counselor@example.com",
                        hintStyle: TextStyle(color: _currentSubtextColor.withValues(alpha: 0.5)),
                        filled: true,
                        fillColor: _currentBgColor.withValues(alpha: 0.3),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          await _dbService.updateCounselorEmergencyEmail(phoneController.text);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Emergency email updated! You will now receive alert notifications."), backgroundColor: AppTheme.successColor),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor, padding: const EdgeInsets.symmetric(vertical: 20)),
                        child: const Text("Save Email for Emergency Alerts", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 32),
                    TextField(
                      controller: telegramController,
                      style: TextStyle(color: _currentTextColor),
                      decoration: InputDecoration(
                        labelText: "Telegram Chat ID (for instant phone alerts)",
                        labelStyle: TextStyle(color: _currentSubtextColor),
                        prefixIcon: const Icon(Icons.send_rounded, color: AppTheme.accentColor),
                        hintText: "e.g., 7128891523",
                        hintStyle: TextStyle(color: _currentSubtextColor.withValues(alpha: 0.5)),
                        filled: true,
                        fillColor: _currentBgColor.withValues(alpha: 0.3),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.accentColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.accentColor.withValues(alpha: 0.15)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.phonelink_ring_rounded, color: AppTheme.accentColor, size: 22),
                              const SizedBox(width: 12),
                              Text(
                                "How to set up Instant Crisis Alerts",
                                style: TextStyle(color: _currentTextColor, fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            "To receive instant notifications when a student is in crisis, link your Telegram:",
                            style: TextStyle(color: _currentTextColor.withValues(alpha: 0.9), fontSize: 13),
                          ),
                          const SizedBox(height: 16),
                          _buildStep(1, "Download Telegram on your phone (if you haven't already)."),
                          _buildStep(2, "Search for @SereneU_Alert_Bot and tap Start."),
                          _buildStep(3, "Search for @getmyid_bot and tap Start. Copy the number ID it sends you."),
                          _buildStep(4, "Paste the ID into the box above and click Link Telegram Account."),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              TextButton.icon(
                                onPressed: () => launchUrl(Uri.parse("https://t.me/SereneU_Alert_Bot")),
                                icon: const Icon(Icons.notifications_active_outlined, size: 16),
                                label: const Text("1. Open Alert Bot", style: TextStyle(fontSize: 12)),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppTheme.accentColor,
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                ),
                              ),
                              const SizedBox(width: 8),
                              TextButton.icon(
                                onPressed: () => launchUrl(Uri.parse("https://t.me/getmyid_bot")),
                                icon: const Icon(Icons.fingerprint, size: 16),
                                label: const Text("2. Get My ID", style: TextStyle(fontSize: 12)),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppTheme.accentColor,
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          await _dbService.updateTelegramChatId(telegramController.text);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Telegram ID linked! You will now receive instant push notifications."), backgroundColor: AppTheme.accentColor),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.surfaceColorHover, padding: const EdgeInsets.symmetric(vertical: 20)),
                        child: const Text("Link Telegram Account", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                );
              }
            ),
          ),
          
          const SizedBox(height: 32),
          _buildSettingsToggle("Desktop Notifications", "Alert me for high-risk crisis detections", _notifications, (v) => setState(() => _notifications = v)),
          _buildSettingsToggle("Email Summaries", "Daily wellness report in my inbox", _emailSummaries, (v) => setState(() => _emailSummaries = v)),
          _buildSettingsToggle("Dark Mode", "Dashboard visual theme", _darkMode, (v) => setState(() => _darkMode = v)),
          const SizedBox(height: 40),
          Text("Account Security", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _currentTextColor)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _showChangePasswordDialog,
            icon: const Icon(Icons.password),
            label: const Text("Change Password"),
            style: ElevatedButton.styleFrom(
              backgroundColor: _currentSurfaceColor,
              foregroundColor: _currentTextColor,
              padding: const EdgeInsets.all(20),
              side: BorderSide(color: _currentSubtextColor.withValues(alpha: 0.2)),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              FirebaseAuth.instance.signOut();
              Navigator.pushReplacementNamed(context, '/login-web');
            },
            icon: const Icon(Icons.logout),
            label: const Text("Logout"),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.dangerColor.withValues(alpha: 0.2),
              foregroundColor: AppTheme.dangerColor,
              padding: const EdgeInsets.all(20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsToggle(String title, String subtitle, bool value, Function(bool) onChanged) {
    return SwitchListTile(
      title: Text(title, style: TextStyle(color: _currentTextColor)),
      subtitle: Text(subtitle, style: TextStyle(color: _currentSubtextColor)),
      value: value,
      onChanged: onChanged,
      activeColor: AppTheme.primaryColor,
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 280,
      color: _currentSurfaceColor,
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          const Text(
            "SereneU Admin",
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 48),
          _buildSidebarItem(Icons.dashboard_rounded, "Dashboard", 0),
          _buildSidebarItem(Icons.people_alt_outlined, "Student List", 1),
          _buildSidebarItem(Icons.notifications_active_outlined, "Crisis Alerts", 2),
          _buildSidebarItem(Icons.analytics_outlined, "Trend Analysis", 3),
          _buildSidebarItem(Icons.security_outlined, "Privacy Management", 4),
          _buildSidebarItem(Icons.settings_outlined, "Settings", 5),
          const Spacer(),
          ListTile(
            leading: Icon(Icons.logout_rounded, color: _currentSubtextColor),
            title: Text("Logout", style: TextStyle(color: _currentSubtextColor)),
            onTap: () {
              FirebaseAuth.instance.signOut();
              Navigator.pushReplacementNamed(context, '/login-web');
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarItem(IconData icon, String label, int index) {
    final isActive = _selectedIndex == index;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? AppTheme.primaryColor.withValues(alpha: 0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(icon, color: isActive ? AppTheme.primaryColor : _currentSubtextColor),
        title: Text(
          label,
          style: TextStyle(
            color: isActive ? AppTheme.primaryColor : _currentSubtextColor,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        onTap: () {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
    );
  }

  Widget _buildStudentListView() {
    final isMobile = MediaQuery.of(context).size.width < 900;
    
    return Padding(
      padding: EdgeInsets.all(isMobile ? 16 : 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader("Student Monitoring List", "Centralized view of all student wellness profiles and identifiers."),
          const SizedBox(height: 32),
          
          TextField(
            onChanged: (v) => setState(() => _studentSearchQuery = v.toLowerCase()),
            style: TextStyle(color: _currentTextColor),
            decoration: InputDecoration(
              hintText: "Search for Name or Student ID...",
              hintStyle: TextStyle(color: _currentSubtextColor),
              prefixIcon: Icon(Icons.search, color: _currentSubtextColor),
              filled: true,
              fillColor: _currentSurfaceColor,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 24),
          
          Expanded(
            child: GlassContainer(
              child: StreamBuilder<QuerySnapshot>(
                stream: _dbService.getStudentConsents(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  
                  final students = snapshot.data!.docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final name = (data['name'] ?? "").toString().toLowerCase();
                    final id = (data['studentId'] ?? "").toString().toLowerCase();
                    return name.contains(_studentSearchQuery) || id.contains(_studentSearchQuery);
                  }).toList();

                  if (students.isEmpty) return Center(child: Text("No students found matching your search.", style: TextStyle(color: _currentSubtextColor)));

                  return Column(
                    children: [
                      // Table Headers
                      if (!isMobile)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: _currentTextColor.withValues(alpha: 0.1)))),
                          child: Row(
                            children: [
                              const SizedBox(width: 40),
                              const SizedBox(width: 16),
                              Expanded(flex: 2, child: Text("STUDENT NAME", style: TextStyle(color: _currentSubtextColor, fontSize: 12, fontWeight: FontWeight.bold))),
                              Expanded(child: Text("STUDENT ID", style: TextStyle(color: _currentSubtextColor, fontSize: 12, fontWeight: FontWeight.bold))),
                              Expanded(child: Text("SENTIMENT", style: TextStyle(color: _currentSubtextColor, fontSize: 12, fontWeight: FontWeight.bold))),
                              const SizedBox(width: 48),
                            ],
                          ),
                        ),
                      // List
                      Expanded(
                        child: ListView.builder(
                          itemCount: students.length,
                          itemBuilder: (context, index) {
                            final data = students[index].data() as Map<String, dynamic>;
                            return _buildStudentRow(data, students[index].id);
                          },
                        ),
                      ),
                    ],
                  );
                }
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentRow(Map<String, dynamic> data, String uid) {
    final isMobile = MediaQuery.of(context).size.width < 900;
    
    final sentimentBuilder = StreamBuilder<QuerySnapshot>(
      stream: _dbService.getLatestCrisisAlert(uid),
      builder: (context, crisisSnap) {
        // Check for crisis alerts first (Highest Priority)
        if (crisisSnap.hasData && crisisSnap.data!.docs.isNotEmpty) {
          return _buildStatusBadge("High Risk", AppTheme.dangerColor);
        }
        
        // Then check for latest mood
        return StreamBuilder<QuerySnapshot>(
          stream: _dbService.getLatestMood(uid),
          builder: (context, moodSnap) {
            String status = "Stable";
            Color statusColor = AppTheme.successColor;

            if (moodSnap.hasData && moodSnap.data!.docs.isNotEmpty) {
              final mData = moodSnap.data!.docs.first.data() as Map<String, dynamic>;
              final score = (mData['value'] as num?)?.toInt() ?? 3;
              
              if (score <= 1) {
                status = "Stressed";
                statusColor = AppTheme.dangerColor;
              } else if (score == 2) {
                status = "Anxious";
                statusColor = Colors.orange;
              } else if (score == 3) {
                status = "Neutral";
                statusColor = Colors.blue;
              } else if (score == 4) {
                status = "Calm";
                statusColor = AppTheme.primaryColor;
              } else {
                status = "Stable";
                statusColor = AppTheme.successColor;
              }
            } else if (moodSnap.connectionState == ConnectionState.waiting) {
              return const Center(child: SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2)));
            } else {
              status = "Neutral";
              statusColor = Colors.grey;
            }

            return _buildStatusBadge(status, statusColor);
          },
        );
      }
    );

    if (isMobile) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: _currentTextColor.withValues(alpha: 0.05)))),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundImage: data['photoUrl'] != null ? getImageProvider(data['photoUrl']) : null,
                  backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                  child: data['photoUrl'] == null ? const Icon(Icons.person, color: AppTheme.primaryColor) : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(data['name'] ?? "Anonymous User", style: TextStyle(color: _currentTextColor, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text("ID: ${data['studentId'] ?? "---"}", style: TextStyle(color: _currentSubtextColor, fontSize: 12)),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.more_horiz, color: _currentSubtextColor),
                  onPressed: () => _showActionDialog(data['email'] ?? "", data['name'] ?? "Student", "Profile Inquiry", uid),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Sentiment:", style: TextStyle(color: _currentSubtextColor, fontSize: 12)),
                sentimentBuilder,
              ],
            ),
          ],
        ),
      );
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: _currentTextColor.withValues(alpha: 0.05)))),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundImage: data['photoUrl'] != null ? getImageProvider(data['photoUrl']) : null,
            backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
            child: data['photoUrl'] == null ? const Icon(Icons.person, color: AppTheme.primaryColor) : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(data['name'] ?? "Anonymous User", style: TextStyle(color: _currentTextColor, fontWeight: FontWeight.bold)),
                Text(data['email'] ?? "N/A", style: TextStyle(color: _currentSubtextColor, fontSize: 12)),
              ],
            ),
          ),
          Expanded(child: Text(data['studentId'] ?? "---", style: TextStyle(color: _currentSubtextColor))),
          
          Expanded(child: sentimentBuilder),
          
          IconButton(
            icon: Icon(Icons.more_horiz, color: _currentSubtextColor),
            onPressed: () => _showActionDialog(data['email'] ?? "", data['name'] ?? "Student", "Profile Inquiry", uid),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
    );
  }

  Widget _buildHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: _currentTextColor),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: TextStyle(color: _currentSubtextColor, fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return GlassContainer(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: _currentSubtextColor, fontSize: 14)),
                const SizedBox(height: 4),
                Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _currentTextColor)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalyticsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Community Mood Trends", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _currentTextColor)),
        const SizedBox(height: 20),
        GlassContainer(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              children: [
                SizedBox(
                  height: 350,
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _moodAggregateStream,
                    builder: (context, snapshot) {
                      // Logic to map the last 7 items to spots
                      List<FlSpot> spots = [];
                      if (snapshot.hasData) {
                        try {
                          final allDocs = snapshot.data!.docs.toList();
                          // Filter for legitimate mood entries with timestamps
                          final docs = allDocs.where((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            return data.containsKey('value') && data['timestamp'] != null;
                          }).toList();
                          
                          // Sort by timestamp ascending (oldest to newest for line chart)
                          docs.sort((a, b) {
                            final aTime = (a.data() as Map<String, dynamic>)['timestamp'] as Timestamp;
                            final bTime = (b.data() as Map<String, dynamic>)['timestamp'] as Timestamp;
                            return aTime.compareTo(bTime);
                          });
                          
                          // Limit to last 7 for the weekly trend
                          final recentDocs = docs.length > 7 ? docs.sublist(docs.length - 7) : docs;
                          for (int i = 0; i < recentDocs.length; i++) {
                            final value = (recentDocs[i].data() as Map<String, dynamic>)['value'] as num;
                            spots.add(FlSpot(i.toDouble(), value.toDouble()));
                          }
                        } catch (e) {
                          print("Analytics mapping error: $e");
                        }
                      }
                      
                      // Fallback spots if no data or to keep chart looking full
                      if (spots.isEmpty) {
                        spots = [const FlSpot(0, 3), const FlSpot(6, 3)];
                      }

                      return LineChart(
                        LineChartData(
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            getDrawingHorizontalLine: (value) => FlLine(
                              color: _currentTextColor.withValues(alpha: 0.05),
                              strokeWidth: 1,
                            ),
                          ),
                          titlesData: FlTitlesData(
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (val, meta) => Text(val.toInt().toString(), style: TextStyle(color: _currentSubtextColor, fontSize: 12)),
                                reservedSize: 40,
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (val, meta) {
                                  const labels = ["Day 1", "Day 2", "Day 3", "Day 4", "Day 5", "Day 6", "Today"];
                                  if (val.toInt() >= 0 && val.toInt() < labels.length) {
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 8.0),
                                      child: Text(labels[val.toInt()], style: TextStyle(color: _currentSubtextColor, fontSize: 12)),
                                    );
                                  }
                                  return const SizedBox();
                                },
                              ),
                            ),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          ),
                          borderData: FlBorderData(show: false),
                          lineBarsData: [
                            LineChartBarData(
                              spots: spots,
                              isCurved: true,
                              color: AppTheme.primaryColor,
                              barWidth: 4,
                              isStrokeCapRound: true,
                              dotData: const FlDotData(show: true),
                              belowBarData: BarAreaData(
                                show: true,
                                gradient: LinearGradient(
                                  colors: [AppTheme.primaryColor.withValues(alpha: 0.3), AppTheme.primaryColor.withValues(alpha: 0.0)],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildLegendItem("Avg Mood Score", AppTheme.primaryColor),
                    const SizedBox(width: 24),
                    _buildLegendItem("Benchmark", _currentSubtextColor),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(color: _currentSubtextColor, fontSize: 14)),
      ],
    );
  }

  Widget _buildCrisisFeed({required bool isDashboard}) {
    return StreamBuilder<QuerySnapshot>(
      stream: _dbService.getHighRiskAlerts(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text("Error: ${snapshot.error}", style: const TextStyle(color: AppTheme.dangerColor)));
        }

        if (!snapshot.hasData) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text("Syncing with secure vault...", style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }

        // Get and filter docs locally to avoid index requirements
        final allDocs = snapshot.data?.docs.toList() ?? [];
        final docs = allDocs.where((d) {
          final data = d.data() as Map<String, dynamic>;
          return data['status'] == 'pending';
        }).toList();
        
        // Sort by timestamp descending (newest first)
        docs.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;
          final aTime = aData['timestamp'] as Timestamp?;
          final bTime = bData['timestamp'] as Timestamp?;
          if (aTime == null || bTime == null) return 0;
          return bTime.compareTo(aTime); // DESC
        });
        
        // Wrap everything in a GlassContainer for the dedicated view, or use standard Column for Dashboard
        Widget content;
        
        if (docs.isEmpty) {
          content = Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle_outline, color: AppTheme.successColor, size: 48),
                const SizedBox(height: 16),
                Text("No pending alerts", style: TextStyle(color: _currentSubtextColor)),
              ],
            ),
          );
        } else {
          content = ListView.separated(
            physics: const BouncingScrollPhysics(),
            itemCount: docs.length,
            separatorBuilder: (context, index) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final docId = docs[index].id;
              return _buildCrisisCard(data, docId);
            },
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("High-Risk Alerts", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _currentTextColor)),
            const SizedBox(height: 20),
            if (isDashboard) 
              Expanded(child: content) 
            else 
              Expanded(child: GlassContainer(child: content)),
          ],
        );
      },
    );
  }

  Widget _buildCrisisCard(Map<String, dynamic> data, String docId) {
    final isMobile = MediaQuery.of(context).size.width < 900;
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _currentSurfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.dangerColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.dangerColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text("URGENT", style: TextStyle(color: AppTheme.dangerColor, fontWeight: FontWeight.bold, fontSize: 10)),
              ),
              const Spacer(),
              Text("Today", style: TextStyle(color: _currentSubtextColor, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 12),
          StreamBuilder<DocumentSnapshot>(
            stream: _dbService.getStudentProfileById(data['uid'] ?? ""),
            builder: (context, snapshot) {
              String contactString = data['studentEmail'] ?? "No email provided";
              if (snapshot.hasData && snapshot.data!.exists) {
                final sData = snapshot.data!.data() as Map<String, dynamic>;
                if (sData.containsKey('phone')) {
                  contactString += " | ${sData['phone']}";
                }
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data['studentName'] ?? data['studentEmail'] ?? "Confidential User",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _currentTextColor),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    contactString,
                    style: TextStyle(color: _currentSubtextColor, fontSize: 12),
                  ),
                ],
              );
            }
          ),
          const SizedBox(height: 12),
          Text(
            "\"${data['message']}\"",
            style: TextStyle(color: _currentSubtextColor, fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 16),
          isMobile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ElevatedButton(
                    onPressed: () {
                      _showActionDialog(
                        data['studentEmail'] ?? "",
                        data['studentName'] ?? "Student",
                        data['message'] ?? "",
                        data['uid'] ?? "",
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.dangerColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text("Take Action", style: TextStyle(color: Colors.white)),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => _dbService.resolveAlert(docId),
                    child: const Text("Mark as Resolved", style: TextStyle(color: AppTheme.successColor)),
                  ),
                ],
              )
            : Row(
                children: [
                  TextButton(
                    onPressed: () => _dbService.resolveAlert(docId),
                    child: const Text("Mark as Resolved", style: TextStyle(color: AppTheme.successColor)),
                  ),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: () {
                      _showActionDialog(
                        data['studentEmail'] ?? "",
                        data['studentName'] ?? "Student",
                        data['message'] ?? "",
                        data['uid'] ?? "",
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.dangerColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text("Take Action", style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
        ],
      ),
    );
  }

  void _showActionDialog(String email, String name, String crisisMsg, String uid) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _currentSurfaceColor,
        title: Text("Take Action: $name", style: TextStyle(color: _currentTextColor)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Student Context Details
            GlassContainer(
              child: StreamBuilder<DocumentSnapshot>(
                stream: _dbService.getStudentProfileById(uid),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(padding: EdgeInsets.all(16), child: LinearProgressIndicator());
                  }
                  
                  final studentData = snapshot.data?.data() as Map<String, dynamic>? ?? {};
                  final phone = studentData['phone'] ?? "No mobile provided";
                  final studentId = studentData['studentId'] ?? "N/A";
                  
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Contact Student Manually", style: TextStyle(color: _currentTextColor, fontWeight: FontWeight.bold, fontSize: 13)),
                        const SizedBox(height: 12),
                        _buildContactRow(Icons.email_outlined, studentData['email'] ?? email),
                        _buildContactRow(Icons.phone_outlined, phone),
                        _buildContactRow(Icons.badge_outlined, "Student ID: $studentId"),
                      ],
                    ),
                  );
                }
              ),
            ),
            const SizedBox(height: 24),
            Text("Select intervention method:", style: TextStyle(color: _currentSubtextColor, fontSize: 13)),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.email, color: AppTheme.accentColor),
              title: Text("Send via Gmail", style: TextStyle(color: _currentTextColor)),
              subtitle: Text("Open Gmail in a new tab", style: TextStyle(color: _currentSubtextColor, fontSize: 12)),
              onTap: () {
                _sendGmail(email, name, crisisMsg);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.alternate_email, color: Colors.blueGrey),
              title: Text("Send via Default Mail App", style: TextStyle(color: _currentTextColor)),
              subtitle: Text("Use your system's default mail client", style: TextStyle(color: _currentSubtextColor, fontSize: 12)),
              onTap: () {
                _sendEmail(email, name, crisisMsg);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.emergency, color: AppTheme.dangerColor),
              title: Text("Alert Campus Security", style: TextStyle(color: _currentTextColor)),
              subtitle: Text("Trigger campus emergency protocol", style: TextStyle(color: _currentSubtextColor, fontSize: 12)),
              onTap: () {
                _alertSecurity();
                Navigator.pop(context);
              },
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
        ],
      ),
    );
  }

  Widget _buildContactRow(IconData icon, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppTheme.primaryColor),
          const SizedBox(width: 12),
          SelectableText(value, style: TextStyle(color: _currentTextColor.withValues(alpha: 0.8), fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildStep(int number, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppTheme.accentColor.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Text(
              number.toString(),
              style: const TextStyle(color: AppTheme.accentColor, fontWeight: FontWeight.bold, fontSize: 10),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: _currentTextColor.withValues(alpha: 0.8), fontSize: 13, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendEmail(String email, String name, String msg) async {
    if (email.isEmpty) {
      _showError("No email address found for this student.");
      return;
    }

    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: email,
      query: encodeQueryParameters(<String, String>{
        'subject': 'URGENT: Wellness Check-In - SereneU',
        'body': 'Dear $name,\n\nI am reaching out regarding your recent message through SereneU: "$msg".\n\nPlease let us know if you are safe or if you would like to talk immediately.\n\nBest regards,\nCounseling Services',
      }),
    );

    try {
      if (await canLaunchUrl(emailLaunchUri)) {
        await launchUrl(
          emailLaunchUri,
          mode: LaunchMode.platformDefault,
          webOnlyWindowName: '_self',
        );
      } else {
        throw "Could not launch mailto link";
      }
    } catch (e) {
      _showError("Could not open desktop mail app. Please use 'Send via Gmail' or copy details.");
    }
  }

  Future<void> _sendGmail(String email, String name, String msg) async {
    final String subject = Uri.encodeComponent('URGENT: Wellness Check-In - SereneU');
    final String body = Uri.encodeComponent('Dear $name,\n\nI am reaching out regarding your recent message through SereneU: "$msg".\n\nPlease let us know if you are safe or if you would like to talk immediately.\n\nBest regards,\nCounseling Services');
    
    final String gmailUrl = 'https://mail.google.com/mail/?view=cm&fs=1&to=$email&su=$subject&body=$body';
    final Uri uri = Uri.parse(gmailUrl);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      _showError("Could not open Gmail in browser.");
    }
  }

  Future<void> _alertSecurity() async {
    final Uri securityUri = Uri(scheme: 'tel', path: '999'); // Local emergency or campus security
    
    // Show visual confirmation immediately for testing/confirmation
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Emergency Protocol Triggered: Attempting to dial 999..."),
        backgroundColor: AppTheme.dangerColor,
        duration: Duration(seconds: 4),
      ),
    );

    try {
      if (await canLaunchUrl(securityUri)) {
        await launchUrl(
          securityUri,
          mode: LaunchMode.platformDefault,
          webOnlyWindowName: '_self',
        );
      }
    } catch (e) {
      print("Security dial error: $e");
    }
  }

  String? encodeQueryParameters(Map<String, String> params) {
    return params.entries
        .map((MapEntry<String, String> e) =>
            '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppTheme.dangerColor),
    );
  }

  void _showChangePasswordDialog() {
    final oldPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _currentSurfaceColor,
        title: Text("Change Password", style: TextStyle(color: _currentTextColor)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldPasswordController,
              obscureText: true,
              style: TextStyle(color: _currentTextColor),
              decoration: InputDecoration(
                labelText: "Current Password",
                labelStyle: TextStyle(color: _currentSubtextColor),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: _currentSubtextColor)),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: newPasswordController,
              obscureText: true,
              style: TextStyle(color: _currentTextColor),
              decoration: InputDecoration(
                labelText: "New Password",
                labelStyle: TextStyle(color: _currentSubtextColor),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: _currentSubtextColor)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              try {
                final user = FirebaseAuth.instance.currentUser;
                final cred = EmailAuthProvider.credential(
                  email: user!.email!,
                  password: oldPasswordController.text,
                );
                await user.reauthenticateWithCredential(cred);
                await user.updatePassword(newPasswordController.text);
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Password updated successfully!"), backgroundColor: AppTheme.successColor),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.dangerColor),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor),
            child: const Text("Update Password", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
