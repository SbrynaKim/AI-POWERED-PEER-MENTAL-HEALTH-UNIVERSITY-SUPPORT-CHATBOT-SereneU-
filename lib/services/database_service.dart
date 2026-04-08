import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:http/http.dart' as http;

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // --- Student Section ---

  // Save student mood entry
  Future<void> saveMood(int value, String label, String? note) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _db.collection('mood_logs').add({
      'uid': user.uid,
      'value': value,
      'label': label,
      'note': note,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  // Get current student's mood history
  Stream<QuerySnapshot> getMyMoodHistory() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _db.collection('mood_logs')
        .where('uid', isEqualTo: user.uid)
        .limit(30)
        .snapshots();
  }

  // Get current user's average mood score
  Stream<double> getMyMoodAverage() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(0.0);

    return _db.collection('mood_logs')
        .where('uid', isEqualTo: user.uid)
        .snapshots().map((snap) {
      if (snap.docs.isEmpty) return 0.0;
      double total = 0;
      for (var doc in snap.docs) {
        final data = doc.data() as Map<String, dynamic>;
        total += (data['value'] as num).toDouble();
      }
      return total / snap.docs.length;
    });
  }

  // Get current user's session count (sum of moods + journals + chats)
  Future<int> getMySessionsCount() async {
    final user = _auth.currentUser;
    if (user == null) return 0;

    int count = 0;
    try {
      final moodSnap = await _db.collection('mood_logs').where('uid', isEqualTo: user.uid).get();
      count += moodSnap.docs.length;
      
      final chatSnap = await _db.collection('chat_sessions').where('uid', isEqualTo: user.uid).get();
      count += chatSnap.docs.length;

      final journalSnap = await _db.collection('students').doc(user.uid).collection('journal_entries').get();
      count += journalSnap.docs.length;
    } catch (e) {
      print("Error getting sessions count: $e");
    }

    return count;
  }

  // Calculate current streak based on continuous days with mood or journal logs
  Future<int> getMyStreak() async {
    final user = _auth.currentUser;
    if (user == null) return 0;

    try {
      final moodSnap = await _db.collection('mood_logs')
          .where('uid', isEqualTo: user.uid)
          .get();
      
      final journalSnap = await _db.collection('students')
          .doc(user.uid)
          .collection('journal_entries')
          .get();

      List<DateTime> allDates = [];
      for (var doc in moodSnap.docs) {
        final data = doc.data();
        if (data['timestamp'] != null) {
           allDates.add((data['timestamp'] as Timestamp).toDate());
        }
      }
      for (var doc in journalSnap.docs) {
          final data = doc.data();
          if (data['timestamp'] != null) {
             allDates.add((data['timestamp'] as Timestamp).toDate());
          }
      }

      if (allDates.isEmpty) return 0;

      Set<DateTime> days = {};
      for (var d in allDates) {
         days.add(DateTime(d.year, d.month, d.day));
      }

      final uniqueDays = days.toList();
      uniqueDays.sort((a, b) => b.compareTo(a)); 

      int streak = 0;
      DateTime today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
      DateTime yesterday = today.subtract(const Duration(days: 1));

      if (!uniqueDays.contains(today) && !uniqueDays.contains(yesterday)) {
          return 0; // Streak broken
      }

      DateTime checkDate = uniqueDays.contains(today) ? today : yesterday;

      for (var d in uniqueDays) {
          if (d.isAtSameMomentAs(checkDate)) {
             streak++;
             checkDate = checkDate.subtract(const Duration(days: 1));
          } else {
             break;
          }
      }

      return streak;

    } catch (e) {
      print("Error getting streak: $e");
      return 0;
    }
  }

  // Save student profile info
  Future<void> saveStudentInfo(String name, String studentId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _db.collection('students').doc(user.uid).set({
      'name': name,
      'studentId': studentId,
      'email': user.email,
      'role': 'student',
      'privacySettings': {
        'shareMoodWithCounselor': true,
        'shareAppUsage': false,
      },
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Update student profile name
  Future<void> updateStudentProfile(String name) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await user.updateDisplayName(name);
    await _db.collection('students').doc(user.uid).set({
      'name': name,
    }, SetOptions(merge: true));
  }

  // Get student data
  Stream<DocumentSnapshot> getStudentData() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();
    
    // Ensure the document exists so we don't get errors fetching it
    _db.collection('students').doc(user.uid).get().then((doc) {
      if (!doc.exists) {
        _db.collection('students').doc(user.uid).set({
          'uid': user.uid,
          'email': user.email,
          'name': user.displayName ?? 'Student',
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    });

    return _db.collection('students').doc(user.uid).snapshots();
  }

  // Get a specific student's profile by UID
  Stream<DocumentSnapshot> getStudentProfileById(String uid) {
    return _db.collection('students').doc(uid).snapshots();
  }

  // Get the most recent mood for a specific student
  Stream<QuerySnapshot> getLatestMood(String uid) {
    return _db.collection('mood_logs')
        .where('uid', isEqualTo: uid)
        .orderBy('timestamp', descending: true)
        .limit(1)
        .snapshots();
  }

  // Check if a student has any pending crisis alerts
  Stream<QuerySnapshot> getLatestCrisisAlert(String uid) {
    return _db.collection('crisis_alerts')
        .where('uid', isEqualTo: uid)
        .where('status', isEqualTo: 'pending')
        .limit(1)
        .snapshots();
  }

  // Update student detailed profile
  Future<void> updateStudentDetailedProfile({
    String? name,
    String? phone,
    String? birthday,
    String? emergencyContact,
    String? emergencyPhone,
    String? faculty,
    String? course,
    String? photoUrl,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    Map<String, dynamic> updates = {};
    if (name != null) {
      await user.updateDisplayName(name);
      updates['name'] = name;
    }
    if (phone != null) updates['phone'] = phone;
    if (birthday != null) updates['birthday'] = birthday;
    if (emergencyContact != null) updates['emergencyContact'] = emergencyContact;
    if (emergencyPhone != null) updates['emergencyPhone'] = emergencyPhone;
    if (faculty != null) updates['faculty'] = faculty;
    if (course != null) updates['course'] = course;
    if (photoUrl != null) {
      if (!photoUrl.startsWith('data:image')) {
        try {
          await user.updatePhotoURL(photoUrl);
        } catch (e) {
          print('Warning: Failed to update auth photo URL: $e');
        }
      }
      updates['photoUrl'] = photoUrl;
    }

    if (updates.isNotEmpty) {
      await _db.collection('students').doc(user.uid).set(updates, SetOptions(merge: true));
    }
  }

  // Update profile photo URL
  Future<void> updateProfilePhoto(String photoUrl) async {
    final user = _auth.currentUser;
    if (user == null) return;
    
    if (!photoUrl.startsWith('data:image')) {
      try {
        await user.updatePhotoURL(photoUrl);
      } catch (e) {
        print('Warning: Failed to update auth photo URL: $e');
      }
    }
    
    await _db.collection('students').doc(user.uid).set({
      'photoUrl': photoUrl,
    }, SetOptions(merge: true));
  }

  // Upload profile photo a real file to Firebase Storage (Wait, we use Base64 now to bypass Storage issues)
  Future<String> uploadProfilePhoto(File file) async {
    final user = _auth.currentUser;
    if (user == null) throw "User not authenticated";
    
    try {
      print("Converting image to base64...");
      final Uint8List fileData = await file.readAsBytes();
      
      // Convert to base64 string
      final String base64String = base64Encode(fileData);
      
      // Safety check: Firestore has a 1MB (~1,048,576 bytes) limit per document.
      // If the base64 string is too large, it will crash Firestore updates.
      if (base64String.length > 900000) {
        throw "Image is too large. Please select a smaller photo or crop it.";
      }
      
      // Create a Data URI for the image so it works nicely (like a URL)
      final String dataUrl = "data:image/jpeg;base64,$base64String";
      
      // Update the profile in auth and firestore
      await updateProfilePhoto(dataUrl);
      
      return dataUrl;
    } catch (e) {
      print("General Upload Error: $e");
      throw "Upload failed: $e";
    }
  }

  // --- Academic Goals ---
  Future<void> addAcademicGoal(String task) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _db.collection('students').doc(user.uid).collection('academic_goals').add({
      'task': task,
      'isCompleted': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot> getAcademicGoals() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();
    return _db.collection('students').doc(user.uid).collection('academic_goals').orderBy('createdAt').snapshots();
  }

  Future<void> toggleAcademicGoal(String goalId, bool isCompleted) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _db.collection('students').doc(user.uid).collection('academic_goals').doc(goalId).update({
      'isCompleted': isCompleted,
    });
  }

  Future<void> deleteAcademicGoal(String goalId) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _db.collection('students').doc(user.uid).collection('academic_goals').doc(goalId).delete();
  }

  // --- Crisis Plan ---
  Future<void> saveCrisisPlan(Map<String, dynamic> plan) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _db.collection('students').doc(user.uid).set({
      'crisisPlan': plan,
    }, SetOptions(merge: true));
  }

  // --- Privacy Settings ---
  Future<void> updatePrivacySettings(Map<String, dynamic> settings) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _db.collection('students').doc(user.uid).update({
      'privacySettings': settings,
    });
  }

  // Log a crisis event from chat
  Future<void> logCrisisEvent(String message) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final alertData = {
      'uid': user.uid,
      'studentName': user.displayName ?? 'Anonymous Student',
      'studentEmail': user.email,
      'message': message,
      'status': 'pending',
      'timestamp': FieldValue.serverTimestamp(),
      'notifiedCounselor': 'counselor@uptm.edu.my',
    };

    await _db.collection('crisis_alerts').add(alertData);

    // Trigger Email Notification Logic
    _triggerCounselorEmail(message, user.displayName ?? user.email ?? "A student");
    
    // Trigger Telegram Notification Logic
    _triggerTelegramAlert(message, user.displayName ?? user.email ?? "A student");
  }

  // Internal helper to handle Email triggers
  Future<void> _triggerCounselorEmail(String message, String student) async {
    try {
      // 1. Fetch all counselors (to ensure the right person gets the alert)
      final counselorSnap = await _db.collection('counselors').get();
      
      if (counselorSnap.docs.isNotEmpty) {
        for (var doc in counselorSnap.docs) {
          final counselorData = doc.data();
          final email = counselorData['emergencyEmail'] ?? counselorData['email'] as String?;
          
          if (email != null && email.isNotEmpty) {
            print("EMAIL TRIGGER: Sending alert to $email regarding $student: $message");
            // For a production app, use the 'Trigger Email' extension from Firebase
            await _db.collection('mail').add({
              'to': [email],
              'message': {
                'subject': 'URGENT: SereneU Student Crisis Alert',
                'text': "Student: $student is in crisis.\n\nMessage: \"$message\"\n\nPlease check the counselor dashboard immediately.",
              },
              'timestamp': FieldValue.serverTimestamp(),
            });

            // Also log in notifications for dashboard history
            await _db.collection('notifications').add({
              'type': 'email_alert',
              'recipient': email,
              'message': "URGENT SereneU: $student is in crisis. Check dashboard.",
              'status': 'queued',
              'timestamp': FieldValue.serverTimestamp(),
            });
          }
        }
      }
    } catch (e) {
      print("Email Notification failed to queue: $e");
    }
  }

  // --- Telegram Bot Integration ---
  Future<void> _triggerTelegramAlert(String message, String student) async {
    try {
      // Step 1: Replace with your actual Bot Token from BotFather
      const String botToken = '8655119870:AAFHWpSg_Kw1tOIYDHb3lkhcdDebHCdfC3U'; 
      
      // Fetch all counselors to check who has linked their Telegram
      final counselorSnap = await _db.collection('counselors').get();
      
      if (counselorSnap.docs.isNotEmpty) {
        for (var doc in counselorSnap.docs) {
          final counselorData = doc.data();
          final String? chatId = counselorData['telegramChatId'] as String?;

          // If this counselor hasn't set up their ID, skip them
          if (chatId == null || chatId.isEmpty) {
            continue;
          }

          final String telegramUrl = 'https://api.telegram.org/bot$botToken/sendMessage';
          
          final String textMsg = "🚨 *URGENT CRISIS ALERT* 🚨\n\n"
              "👤 *Student:* $student\n"
              "💬 *Message:* \"$message\"\n\n"
              "⚠️ _Please log in to the SereneU dashboard immediately._";

          final response = await http.post(
            Uri.parse(telegramUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'chat_id': chatId,
              'text': textMsg,
              'parse_mode': 'Markdown',
            }),
          );

          if (response.statusCode == 200) {
            print("Telegram alert sent successfully to $chatId");
          } else {
            print("Failed to send Telegram alert to $chatId: ${response.statusCode} - ${response.body}");
          }
        }
      }
    } catch (e) {
      print("Error sending Telegram alert: $e");
    }
  }


  // --- Chat Section ---

  // Create a new chat session
  Future<String> createChatSession(String title) async {
    final user = _auth.currentUser;
    if (user == null) return '';

    final docRef = await _db.collection('chat_sessions').add({
      'uid': user.uid,
      'title': title,
      'lastMessage': '',
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  // Get current user's chat sessions
  Stream<QuerySnapshot> getChatSessions() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _db.collection('chat_sessions')
        .where('uid', isEqualTo: user.uid)
        .snapshots();
  }

  // Get messages for a specific session
  Stream<QuerySnapshot> getChatMessages(String chatId) {
    return _db.collection('chat_sessions')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // Save a message to a session
  Future<void> saveChatMessage(String chatId, String text, String sender) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final batch = _db.batch();

    final msgRef = _db.collection('chat_sessions').doc(chatId).collection('messages').doc();
    batch.set(msgRef, {
      'text': text,
      'sender': sender,
      'timestamp': FieldValue.serverTimestamp(),
    });

    final sessionRef = _db.collection('chat_sessions').doc(chatId);
    batch.update(sessionRef, {
      'lastMessage': text,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  // Update session title (e.g. from first message)
  Future<void> updateChatSessionTitle(String chatId, String title) async {
    await _db.collection('chat_sessions').doc(chatId).update({
      'title': title,
    });
  }

  // --- Counselor Section (Web Dashboard) ---

  // Get aggregated mood data (Filtered/Sorted in UI to avoid index requirement)
  Stream<QuerySnapshot> getAggregatedMoods() {
    return _db.collection('mood_logs').snapshots();
  }

  // Helper to anonymize names (Privacy Feature)
  static String maskName(String? name) {
    if (name == null || name.isEmpty) return "Confidential User";
    List<String> parts = name.split(" ");
    return parts.map((p) => p.length > 1 
      ? "${p[0]}***${p[p.length-1]}" 
      : "${p[0]}***").join(" ");
  }

  // Get high-risk crisis alerts (Filtered/Sorted in UI to avoid index requirement)
  Stream<QuerySnapshot> getHighRiskAlerts() {
    return _db.collection('crisis_alerts').snapshots();
  }

  // Mark alert as reviewed
  Future<void> resolveAlert(String alertId) async {
    await _db.collection('crisis_alerts').doc(alertId).update({
      'status': 'resolved',
      'resolvedAt': FieldValue.serverTimestamp(),
    });
  }

  // Save counselor info
  Future<void> saveCounselorInfo(String name, String licenseId, {String? phone}) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _db.collection('counselors').doc(user.uid).set({
      'name': name,
      'licenseId': licenseId,
      'phone': phone,
      'email': user.email,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Update counselor emergency email for alerts
  Future<void> updateCounselorEmergencyEmail(String email) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _db.collection('counselors').doc(user.uid).update({
      'emergencyEmail': email,
    });
  }

  // Update counselor Telegram Chat ID for alerts
  Future<void> updateTelegramChatId(String chatId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _db.collection('counselors').doc(user.uid).set({
      'telegramChatId': chatId,
    }, SetOptions(merge: true));
  }

  // Get current counselor profile
  Stream<DocumentSnapshot> getCounselorProfile() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();
    return _db.collection('counselors').doc(user.uid).snapshots();
  }

  // --- Counselor Analytics Helpers ---

  // Get total student count
  Stream<int> getStudentCount() {
    return _db.collection('students').snapshots().map((snap) => snap.docs.length);
  }

  // Get crisis alert statistics
  Stream<Map<String, int>> getCrisisStats() {
    return _db.collection('crisis_alerts').snapshots().map((snap) {
      int pending = snap.docs.where((d) => d['status'] == 'pending').length;
      int resolved = snap.docs.where((d) => d['status'] == 'resolved').length;
      return {'pending': pending, 'resolved': resolved};
    });
  }

  // Get average mood score across all students
  Stream<double> getMoodAverage() {
    return _db.collection('mood_logs').snapshots().map((snap) {
      if (snap.docs.isEmpty) return 0.0;
      double total = 0;
      // Use up to 100 most recent items if sorted, or just first 100 for avg
      final docs = snap.docs.length > 100 ? snap.docs.sublist(0, 100) : snap.docs;
      for (var doc in docs) {
        final data = doc.data() as Map<String, dynamic>;
        total += (data['value'] as num).toDouble();
      }
      return total / snap.docs.length;
    });
  }

  // Get list of student consents (Privacy Management)
  Stream<QuerySnapshot> getStudentConsents() {
    return _db.collection('students')
        .where('role', isEqualTo: 'student')
        .snapshots();
  }

  // Save journal entry
  Future<void> saveJournalEntry(String content) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _db.collection('students').doc(user.uid).collection('journal_entries').add({
      'content': content,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  // Get current student's journal history
  Stream<QuerySnapshot> getJournalHistory() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();
    return _db.collection('students')
        .doc(user.uid)
        .collection('journal_entries')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }
}
