import 'package:flutter/material.dart';

import '../../screens/splash/splash_screen.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/auth/register_screen.dart';
import '../../screens/auth/forgot_password_screen.dart';
import '../../screens/auth/onboarding_screen.dart';
import '../../screens/main/main_screen.dart';
import '../../screens/main/home/home_screen.dart';
import '../../screens/main/documents/documents_screen.dart';
import '../../screens/main/documents/document_upload_screen.dart';
import '../../screens/main/documents/document_viewer_screen.dart';
import '../../screens/main/goals/goals_screen.dart';
import '../../screens/main/goals/create_goal_screen.dart';
import '../../screens/main/goals/goal_detail_screen.dart';
import '../../screens/main/goals/roadmap_screen.dart';
import '../../screens/main/chat/chat_screen.dart';
import '../../screens/main/progress/progress_screen.dart';
import '../../screens/tasks/tasks_screen.dart';
import '../../screens/tasks/task_detail_screen.dart';
import '../../screens/settings/settings_screen.dart';
import '../../screens/settings/profile_screen.dart';

class AppRoutes {
  // Route names
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String onboarding = '/onboarding';
  static const String main = '/main';
  static const String home = '/home';
  static const String documents = '/documents';
  static const String documentUpload = '/documents/upload';
  static const String documentViewer = '/documents/view';
  static const String goals = '/goals';
  static const String createGoal = '/goals/create';
  static const String goalDetail = '/goals/detail';
  static const String roadmap = '/goals/roadmap';
  static const String chat = '/chat';
  static const String progress = '/progress';
  static const String tasks = '/tasks';
  static const String taskDetail = '/tasks/detail';
  static const String settings = '/settings';
  static const String profile = '/settings/profile';

  // Static routes
  static Map<String, WidgetBuilder> get routes => {
        splash: (context) => const SplashScreen(),
        login: (context) => const LoginScreen(),
        register: (context) => const RegisterScreen(),
        forgotPassword: (context) => const ForgotPasswordScreen(),
        onboarding: (context) => const OnboardingScreen(),
        main: (context) => const MainScreen(),
        home: (context) => const HomeScreen(),
        documents: (context) => const DocumentsScreen(),
        documentUpload: (context) => const DocumentUploadScreen(),
        goals: (context) => const GoalsScreen(),
        createGoal: (context) => const CreateGoalScreen(),
        chat: (context) => const ChatScreen(),
        progress: (context) => const ProgressScreen(),
        tasks: (context) => const TasksScreen(),
        settings: (context) => const SettingsScreen(),
        profile: (context) => const ProfileScreen(),
      };

  // Route generator for routes with arguments
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case documentViewer:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (context) => DocumentViewerScreen(
            documentId: args?['documentId'] ?? '',
          ),
        );

      case goalDetail:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (context) => GoalDetailScreen(
            goalId: args?['goalId'] ?? '',
          ),
        );

      case roadmap:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (context) => RoadmapScreen(
            goalId: args?['goalId'] ?? '',
          ),
        );

      case taskDetail:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (context) => TaskDetailScreen(
            taskId: args?['taskId'] ?? '',
          ),
        );

      default:
        return null;
    }
  }

  // Navigation helpers
  static void navigateTo(BuildContext context, String routeName, {Object? arguments}) {
    Navigator.pushNamed(context, routeName, arguments: arguments);
  }

  static void navigateAndReplace(BuildContext context, String routeName, {Object? arguments}) {
    Navigator.pushReplacementNamed(context, routeName, arguments: arguments);
  }

  static void navigateAndClear(BuildContext context, String routeName, {Object? arguments}) {
    Navigator.pushNamedAndRemoveUntil(
      context,
      routeName,
      (route) => false,
      arguments: arguments,
    );
  }

  static void pop(BuildContext context, [dynamic result]) {
    Navigator.pop(context, result);
  }

  // Page transitions
  static PageRouteBuilder<T> fadeTransition<T>(Widget page) {
    return PageRouteBuilder<T>(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
  }

  static PageRouteBuilder<T> slideTransition<T>(Widget page) {
    return PageRouteBuilder<T>(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(1.0, 0.0);
        const end = Offset.zero;
        const curve = Curves.easeInOut;
        var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
        return SlideTransition(
          position: animation.drive(tween),
          child: child,
        );
      },
    );
  }
}
