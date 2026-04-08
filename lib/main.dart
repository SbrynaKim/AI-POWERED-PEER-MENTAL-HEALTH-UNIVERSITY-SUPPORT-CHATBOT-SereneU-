import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'firebase_options.dart';
import 'theme/app_theme.dart';

import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/self_care_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/register_screen.dart';
import 'screens/mood_tracking_screen.dart';
import 'screens/edit_profile_screen.dart';
import 'screens/academic_goals_screen.dart';
import 'screens/crisis_plan_screen.dart';
import 'screens/privacy_settings_screen.dart';
import 'screens/support_info_screen.dart';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'screens/web/counselor_dashboard.dart';
import 'screens/web/login_web_screen.dart';
import 'screens/web/register_web_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load .env
  await dotenv.load(fileName: ".env");

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SereneU Counselor',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      initialRoute: '/',
      routes: {
        '/': (context) => const AuthWrapper(),
        '/onboarding': (context) => const OnboardingScreen(),
        '/dashboard': (context) => const DashboardScreen(),
        '/chat': (context) => const ChatScreen(),
        '/self-care': (context) => const SelfCareScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/settings': (context) => const SettingsScreen(),
        '/register': (context) => const RegisterScreen(),
        '/mood-tracking': (context) => const MoodTrackingScreen(),
        '/edit-profile': (context) => const EditProfileScreen(),
        '/academic-goals': (context) => const AcademicGoalsScreen(),
        '/crisis-plan': (context) => const CrisisPlanScreen(),
        '/privacy-settings': (context) => const PrivacySettingsScreen(),
        '/help-center': (context) => const SupportInfoScreen(
          title: "Help Center",
          content: "Welcome to SereneU Help Center.\n\n"
              "1. How to use the chatbot?\nJust go to the Chat tab and start typing. Our AI companion is here to listen.\n\n"
              "2. Where do my mood logs go?\nThey are saved locally on your account. You can view them in the Dashboard.\n\n"
              "3. Is this anonymous?\nYes, counselors only see aggregated, anonymized trends unless you specify otherwise.",
        ),
        '/report-issue': (context) => const SupportInfoScreen(
          title: "Report an Issue",
          content: "",
          isReport: true,
        ),
        '/terms': (context) => const SupportInfoScreen(
          title: "Terms of Service",
          content: "By using SereneU, you agree to:\n\n"
              "1. Use the platform for personal wellness support.\n"
              "2. Respect the privacy of other students.\n"
              "3. Understand that this is NOT a medical diagnosis tool.\n"
              "4. In case of emergency, contact professional services immediately.",
        ),
        '/admin': (context) => const CounselorDashboard(),
        '/login-web': (context) => const LoginWebScreen(),
        '/register-web': (context) => const RegisterWebScreen(),
      },
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        
        if (snapshot.hasData) {
          return kIsWeb ? const CounselorDashboard() : const DashboardScreen();
        }
        
        return kIsWeb ? const LoginWebScreen() : const LoginScreen();
      },
    );
  }
}
