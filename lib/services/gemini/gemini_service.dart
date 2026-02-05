import 'dart:convert';
import 'dart:typed_data';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../../config/constants.dart';
import '../../models/user_model.dart';
import '../../models/document_model.dart';
import '../../models/roadmap_model.dart';
import '../../models/task_model.dart';
import '../../models/message_model.dart';

class GeminiService {
  late final GenerativeModel _model;
  late final GenerativeModel _chatModel;

  GeminiService() {
    _model = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: AppConstants.geminiApiKey,
      generationConfig: GenerationConfig(
        temperature: 0.7,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 8192,
      ),
    );

    _chatModel = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: AppConstants.geminiApiKey,
      generationConfig: GenerationConfig(
        temperature: 0.8,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 2048,
      ),
    );
  }

  // Analyze goal and create personalized roadmap
  Future<GeminiResult<RoadmapModel>> analyzeGoalAndCreateRoadmap({
    required String goalText,
    List<DocumentModel>? documents,
    int? timelineMonths,
  }) async {
    try {
      final documentContext = documents != null && documents.isNotEmpty
          ? documents
              .where((d) => d.summary != null || d.textContent != null)
              .map((d) => d.summary ?? d.textContent ?? '')
              .take(3)
              .join('\n\n')
          : '';

      final prompt = '''
${AppConstants.roadmapSystemPrompt}

${documentContext.isNotEmpty ? "User's Background (from documents):\n$documentContext\n" : ''}

Goal: $goalText
${timelineMonths != null ? 'Preferred timeline: $timelineMonths months' : ''}

Please create a detailed, personalized roadmap for achieving this goal. Make it realistic and achievable.

Respond ONLY with valid JSON in the specified format.
''';

      final response = await _model.generateContent([Content.text(prompt)]);
      final responseText = response.text;

      if (responseText == null || responseText.isEmpty) {
        return GeminiResult.failure('Failed to generate roadmap. Please try again.');
      }

      // Parse JSON from response
      final jsonString = _extractJson(responseText);
      if (jsonString == null) {
        return GeminiResult.failure('Invalid response format. Please try again.');
      }

      final jsonData = json.decode(jsonString) as Map<String, dynamic>;

      // Convert to RoadmapModel
      final phases = (jsonData['phases'] as List).map((phaseData) {
        return PhaseModel(
          number: phaseData['number'] ?? 0,
          title: phaseData['title'] ?? '',
          description: phaseData['description'] ?? '',
          durationMonths: phaseData['durationMonths'] ?? phaseData['duration_months'] ?? 1,
          milestones: (phaseData['milestones'] as List? ?? [])
              .map((m) => MilestoneModel(title: m.toString()))
              .toList(),
          status: 'not_started',
        );
      }).toList();

      final roadmap = RoadmapModel(
        id: '',
        goalId: '',
        userId: '',
        title: jsonData['title'] ?? goalText,
        description: jsonData['description'] ?? '',
        totalDurationMonths: jsonData['totalDurationMonths'] ??
            phases.fold(0, (sum, p) => sum + p.durationMonths),
        phases: phases,
        createdAt: DateTime.now(),
      );

      return GeminiResult.success(roadmap);
    } catch (e) {
      return GeminiResult.failure('Error generating roadmap: ${e.toString()}');
    }
  }

  // Generate weekly tasks from current phase
  Future<GeminiResult<List<TaskModel>>> generateWeeklyTasks({
    required PhaseModel currentPhase,
    required UserModel user,
    int? completedMilestones,
  }) async {
    try {
      final prompt = '''
${AppConstants.taskGenerationPrompt}

User Profile:
- Available time per day: ${user.availableTimePerDay} minutes

Current Phase: ${currentPhase.title}
Phase Description: ${currentPhase.description}
Milestones to work on:
${currentPhase.milestones.asMap().entries.map((e) => '${e.key + 1}. ${e.value}').join('\n')}

${completedMilestones != null ? 'Completed milestones: $completedMilestones' : ''}

Generate 5-7 specific, actionable tasks for this week that will help progress through this phase. Each task should be completable in one sitting and contribute to the milestones.

Respond ONLY with valid JSON.
''';

      final response = await _model.generateContent([Content.text(prompt)]);
      final responseText = response.text;

      if (responseText == null || responseText.isEmpty) {
        return GeminiResult.failure('Failed to generate tasks. Please try again.');
      }

      final jsonString = _extractJson(responseText);
      if (jsonString == null) {
        return GeminiResult.failure('Invalid response format. Please try again.');
      }

      final jsonData = json.decode(jsonString) as Map<String, dynamic>;
      final tasksData = jsonData['tasks'] as List;

      final tasks = tasksData.map((taskData) {
        return TaskModel(
          id: '',
          userId: user.id,
          title: taskData['title'] ?? '',
          description: taskData['description'] ?? '',
          priority: taskData['priority'] ?? 'medium',
          estimatedMinutes: taskData['estimatedMinutes'] ?? 60,
          status: 'todo',
          createdAt: DateTime.now(),
          dueDate: DateTime.now().add(const Duration(days: 7)),
        );
      }).toList();

      return GeminiResult.success(tasks);
    } catch (e) {
      return GeminiResult.failure('Error generating tasks: ${e.toString()}');
    }
  }

  // Generate daily tasks
  Future<GeminiResult<List<TaskModel>>> generateDailyTasks({
    required UserModel user,
    required List<TaskModel> pendingTasks,
    PhaseModel? currentPhase,
  }) async {
    try {
      final pendingTasksText = pendingTasks.isNotEmpty
          ? pendingTasks.take(10).map((t) => '- ${t.title}').join('\n')
          : 'No pending tasks';

      final prompt = '''
Based on the user's pending tasks and current phase, suggest 3-5 tasks to focus on today.

User's available time: ${user.availableTimePerDay} minutes

Pending Tasks:
$pendingTasksText

${currentPhase != null ? 'Current Phase: ${currentPhase.title}\n${currentPhase.description}' : ''}

Select and prioritize the most important tasks for today, or suggest new quick tasks if needed. Total estimated time should not exceed available time.

Respond with JSON:
{
  "tasks": [
    {
      "title": "Task title",
      "description": "Description",
      "estimatedMinutes": 30,
      "priority": "high"
    }
  ]
}
''';

      final response = await _model.generateContent([Content.text(prompt)]);
      final responseText = response.text;

      if (responseText == null || responseText.isEmpty) {
        return GeminiResult.failure('Failed to generate tasks. Please try again.');
      }

      final jsonString = _extractJson(responseText);
      if (jsonString == null) {
        return GeminiResult.failure('Invalid response format. Please try again.');
      }

      final jsonData = json.decode(jsonString) as Map<String, dynamic>;
      final tasksData = jsonData['tasks'] as List;

      final tasks = tasksData.map((taskData) {
        return TaskModel(
          id: '',
          userId: user.id,
          title: taskData['title'] ?? '',
          description: taskData['description'] ?? '',
          priority: taskData['priority'] ?? 'medium',
          estimatedMinutes: taskData['estimatedMinutes'] ?? 30,
          status: 'todo',
          createdAt: DateTime.now(),
          dueDate: DateTime.now(),
        );
      }).toList();

      return GeminiResult.success(tasks);
    } catch (e) {
      return GeminiResult.failure('Error generating tasks: ${e.toString()}');
    }
  }

  // Chat with AI assistant
  Future<GeminiResult<String>> chatWithContext({
    required String userMessage,
    required UserModel user,
    List<MessageModel>? conversationHistory,
    List<DocumentModel>? documents,
  }) async {
    try {
      // Build context from conversation history
      final historyContext = conversationHistory != null && conversationHistory.isNotEmpty
          ? conversationHistory
              .take(10)
              .map((m) => '${m.isUser ? 'User' : 'Assistant'}: ${m.content}')
              .join('\n\n')
          : '';

      // Build context from documents
      final documentContext = documents != null && documents.isNotEmpty
          ? documents
              .where((d) => d.summary != null || d.textContent != null)
              .take(3)
              .map((d) => 'Document "${d.filename}": ${d.summary ?? d.textContent?.substring(0, 500) ?? ''}')
              .join('\n\n')
          : '';

      final prompt = '''
${AppConstants.chatSystemPrompt}

User Profile:
- Name: ${user.name}
- Profession: ${user.profession ?? 'Not specified'}

${documentContext.isNotEmpty ? "User's Documents:\n$documentContext\n" : ''}

${historyContext.isNotEmpty ? "Conversation History:\n$historyContext\n" : ''}

User: $userMessage

Respond helpfully and concisely. Use markdown formatting where appropriate.
''';

      final response = await _chatModel.generateContent([Content.text(prompt)]);
      final responseText = response.text;

      if (responseText == null || responseText.isEmpty) {
        return GeminiResult.failure('Failed to generate response. Please try again.');
      }

      return GeminiResult.success(responseText);
    } catch (e) {
      return GeminiResult.failure('Error: ${e.toString()}');
    }
  }

  // Chat with audio input - Gemini processes the audio directly
  Future<GeminiResult<String>> chatWithAudio({
    required Uint8List audioBytes,
    required String mimeType,
    required UserModel user,
    List<MessageModel>? conversationHistory,
    List<DocumentModel>? documents,
  }) async {
    try {
      // Build context from conversation history
      final historyContext = conversationHistory != null && conversationHistory.isNotEmpty
          ? conversationHistory
              .take(10)
              .map((m) {
                if (m.isAudio) {
                  return '${m.isUser ? 'User' : 'Assistant'}: [Voice Message]';
                }
                return '${m.isUser ? 'User' : 'Assistant'}: ${m.content}';
              })
              .join('\n\n')
          : '';

      // Build context from documents
      final documentContext = documents != null && documents.isNotEmpty
          ? documents
              .where((d) => d.summary != null || d.textContent != null)
              .take(3)
              .map((d) => 'Document "${d.filename}": ${d.summary ?? d.textContent?.substring(0, 500) ?? ''}')
              .join('\n\n')
          : '';

      final systemPrompt = '''
${AppConstants.chatSystemPrompt}

User Profile:
- Name: ${user.name}
- Profession: ${user.profession ?? 'Not specified'}

${documentContext.isNotEmpty ? "User's Documents:\n$documentContext\n" : ''}

${historyContext.isNotEmpty ? "Conversation History:\n$historyContext\n" : ''}

The user has sent a voice message. Listen to the audio and respond helpfully and concisely. Use markdown formatting where appropriate.
''';

      // Create content with audio
      final response = await _chatModel.generateContent([
        Content.multi([
          TextPart(systemPrompt),
          DataPart(mimeType, audioBytes),
        ]),
      ]);

      final responseText = response.text;

      if (responseText == null || responseText.isEmpty) {
        return GeminiResult.failure('Failed to process audio. Please try again.');
      }

      return GeminiResult.success(responseText);
    } catch (e) {
      return GeminiResult.failure('Error processing audio: ${e.toString()}');
    }
  }

  // Analyze document and generate summary
  Future<GeminiResult<DocumentAnalysis>> analyzeDocument(String documentText) async {
    try {
      final prompt = '''
Analyze the following document and provide:
1. A concise summary (2-3 sentences)
2. Key concepts or skills mentioned
3. Main topics covered

Document:
$documentText

Respond with JSON:
{
  "summary": "Brief summary of the document",
  "keyConceptsSorted": ["concept1", "concept2", "concept3"],
  "mainTopics": ["topic1", "topic2"],
  "documentType": "cv|notes|article|other"
}
''';

      final response = await _model.generateContent([Content.text(prompt)]);
      final responseText = response.text;

      if (responseText == null || responseText.isEmpty) {
        return GeminiResult.failure('Failed to analyze document. Please try again.');
      }

      final jsonString = _extractJson(responseText);
      if (jsonString == null) {
        return GeminiResult.failure('Invalid response format. Please try again.');
      }

      final jsonData = json.decode(jsonString) as Map<String, dynamic>;

      return GeminiResult.success(DocumentAnalysis(
        summary: jsonData['summary'] ?? '',
        keyConcepts: List<String>.from(jsonData['keyConcepts'] ?? []),
        mainTopics: List<String>.from(jsonData['mainTopics'] ?? []),
        documentType: jsonData['documentType'] ?? 'other',
      ));
    } catch (e) {
      return GeminiResult.failure('Error analyzing document: ${e.toString()}');
    }
  }

  // Generate progress insights
  Future<GeminiResult<List<String>>> generateProgressInsights({
    required Map<String, dynamic> progressData,
    required UserModel user,
  }) async {
    try {
      final prompt = '''
${AppConstants.insightsPrompt}

User: ${user.name}

Progress Data:
- Tasks completed this week: ${progressData['tasksCompleted'] ?? 0}
- Tasks planned: ${progressData['tasksPlanned'] ?? 0}
- Time spent: ${progressData['minutesSpent'] ?? 0} minutes
- Current streak: ${progressData['streak'] ?? 0} days
- Completion rate: ${progressData['completionRate'] ?? 0}%

Provide personalized, actionable insights based on this data.

Respond ONLY with valid JSON.
''';

      final response = await _model.generateContent([Content.text(prompt)]);
      final responseText = response.text;

      if (responseText == null || responseText.isEmpty) {
        return GeminiResult.failure('Failed to generate insights. Please try again.');
      }

      final jsonString = _extractJson(responseText);
      if (jsonString == null) {
        return GeminiResult.failure('Invalid response format. Please try again.');
      }

      final jsonData = json.decode(jsonString) as Map<String, dynamic>;
      final insights = List<String>.from(jsonData['insights'] ?? []);

      return GeminiResult.success(insights);
    } catch (e) {
      return GeminiResult.failure('Error generating insights: ${e.toString()}');
    }
  }

  // Extract JSON from response (handles markdown code blocks)
  String? _extractJson(String text) {
    // Try to find JSON in markdown code block
    final codeBlockRegex = RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```');
    final codeBlockMatch = codeBlockRegex.firstMatch(text);
    if (codeBlockMatch != null) {
      return codeBlockMatch.group(1)?.trim();
    }

    // Try to find raw JSON
    final jsonRegex = RegExp(r'\{[\s\S]*\}');
    final jsonMatch = jsonRegex.firstMatch(text);
    if (jsonMatch != null) {
      return jsonMatch.group(0);
    }

    return null;
  }
}

class GeminiResult<T> {
  final bool isSuccess;
  final T? data;
  final String? errorMessage;

  GeminiResult._({
    required this.isSuccess,
    this.data,
    this.errorMessage,
  });

  factory GeminiResult.success(T data) {
    return GeminiResult._(isSuccess: true, data: data);
  }

  factory GeminiResult.failure(String message) {
    return GeminiResult._(isSuccess: false, errorMessage: message);
  }
}

class DocumentAnalysis {
  final String summary;
  final List<String> keyConcepts;
  final List<String> mainTopics;
  final String documentType;

  DocumentAnalysis({
    required this.summary,
    required this.keyConcepts,
    required this.mainTopics,
    required this.documentType,
  });
}
