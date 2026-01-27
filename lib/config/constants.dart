class AppConstants {
  // App Info
  static const String appName = 'LifeOS AI';
  static const String appTagline = 'Your Intelligent Digital Brain';
  static const String appVersion = '1.0.0';

  // API Keys (Replace with your actual keys or use environment variables)
  static const String geminiApiKey = 'AIzaSyA55NthKuQe9vRI3-JDyXBq3C1BPmiXqvY';

  // Firebase Collections
  static const String usersCollection = 'users';
  static const String goalsCollection = 'goals';
  static const String roadmapsCollection = 'roadmaps';
  static const String tasksCollection = 'tasks';
  static const String documentsCollection = 'documents';
  static const String conversationsCollection = 'conversations';
  static const String messagesCollection = 'messages';
  static const String progressCollection = 'progress';

  // Storage Paths
  static const String userDocumentsPath = 'users/{userId}/documents';
  static const String userProfilePath = 'users/{userId}/profile';

  // Validation
  static const int minPasswordLength = 8;
  static const int minNameLength = 2;
  static const int maxFileSize = 10 * 1024 * 1024; // 10MB

  // UI Constants
  static const double defaultPadding = 16.0;
  static const double smallPadding = 8.0;
  static const double largePadding = 24.0;
  static const double defaultBorderRadius = 16.0;
  static const double smallBorderRadius = 8.0;
  static const double largeBorderRadius = 24.0;

  // Animation Durations
  static const Duration shortAnimation = Duration(milliseconds: 200);
  static const Duration mediumAnimation = Duration(milliseconds: 400);
  static const Duration longAnimation = Duration(milliseconds: 600);

  // Date Formats
  static const String dateFormat = 'MMM dd, yyyy';
  static const String timeFormat = 'hh:mm a';
  static const String dateTimeFormat = 'MMM dd, yyyy hh:mm a';

  // Task Priorities
  static const String priorityHigh = 'high';
  static const String priorityMedium = 'medium';
  static const String priorityLow = 'low';

  // Task Status
  static const String statusTodo = 'todo';
  static const String statusInProgress = 'in_progress';
  static const String statusCompleted = 'completed';

  // Goal Status
  static const String goalActive = 'active';
  static const String goalCompleted = 'completed';
  static const String goalPaused = 'paused';

  // Phase Status
  static const String phaseNotStarted = 'not_started';
  static const String phaseInProgress = 'in_progress';
  static const String phaseCompleted = 'completed';

  // Available Time Options (in minutes)
  static const List<int> availableTimeOptions = [30, 60, 120, 180, 240];

  // Gemini Prompts
  static const String roadmapSystemPrompt = '''
You are an expert life coach and learning strategist. Your task is to create personalized learning roadmaps that help users achieve their goals.

When creating a roadmap:
1. Analyze the user's goal, background, and available resources
2. Break down the goal into 3-5 distinct phases
3. Each phase should have clear milestones and estimated duration
4. Consider the user's available time per day
5. Make the plan realistic and achievable

Always respond with valid JSON in the following format:
{
  "title": "Goal Title",
  "description": "Brief description of the roadmap",
  "totalDurationMonths": 12,
  "phases": [
    {
      "number": 1,
      "title": "Phase Title",
      "description": "Phase description",
      "durationMonths": 3,
      "milestones": [
        "Milestone 1",
        "Milestone 2",
        "Milestone 3"
      ]
    }
  ]
}
''';

  static const String taskGenerationPrompt = '''
You are a productivity expert. Generate actionable daily tasks based on the current phase of the user's learning roadmap.

For each task:
1. Make it specific and actionable
2. Estimate realistic time to complete
3. Assign appropriate priority
4. Ensure it contributes to the current phase goals

Respond with valid JSON:
{
  "tasks": [
    {
      "title": "Task title",
      "description": "Detailed description",
      "estimatedMinutes": 60,
      "priority": "high|medium|low"
    }
  ]
}
''';

  static const String chatSystemPrompt = '''
You are LifeOS AI, an intelligent personal assistant that helps users achieve their goals. You have access to the user's documents, goals, and progress data.

Guidelines:
1. Be helpful, encouraging, and supportive
2. Provide specific, actionable advice
3. Reference the user's documents and goals when relevant
4. Keep responses concise but comprehensive
5. Use markdown formatting for better readability
6. Celebrate achievements and provide motivation
''';

  static const String insightsPrompt = '''
You are an analytics expert. Analyze the user's progress data and provide actionable insights.

Provide 3-5 insights that are:
1. Based on actual performance patterns
2. Actionable and specific
3. Encouraging and motivating

Respond with valid JSON:
{
  "insights": [
    "Insight 1",
    "Insight 2",
    "Insight 3"
  ]
}
''';
}
