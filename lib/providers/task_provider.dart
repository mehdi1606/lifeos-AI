import 'dart:async';
import 'package:flutter/material.dart';
import '../services/firebase/firestore_service.dart';
import '../services/gemini/gemini_service.dart';
import '../models/task_model.dart';
import '../models/user_model.dart';
import '../models/roadmap_model.dart';

class TaskProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final GeminiService _geminiService = GeminiService();

  List<TaskModel> _tasks = [];
  List<TaskModel> _todayTasks = [];
  TaskModel? _selectedTask;
  bool _isLoading = false;
  bool _isGenerating = false;
  String? _errorMessage;
  StreamSubscription? _tasksSubscription;
  StreamSubscription? _todayTasksSubscription;

  List<TaskModel> get tasks => _tasks;
  List<TaskModel> get todayTasks => _todayTasks;
  List<TaskModel> get pendingTasks => _tasks.where((t) => t.status != 'completed').toList();
  List<TaskModel> get completedTasks => _tasks.where((t) => t.status == 'completed').toList();
  TaskModel? get selectedTask => _selectedTask;
  bool get isLoading => _isLoading;
  bool get isGenerating => _isGenerating;
  String? get errorMessage => _errorMessage;

  int get todayCompletedCount => _todayTasks.where((t) => t.isCompleted).length;
  int get todayTotalCount => _todayTasks.length;

  void loadTasks(String userId) {
    _tasksSubscription?.cancel();
    _tasksSubscription = _firestoreService.getTasksStream(userId).listen(
      (tasks) {
        _tasks = tasks;
        _isLoading = false;
        notifyListeners();
      },
      onError: (error) {
        _errorMessage = error.toString();
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  void loadTodayTasks(String userId) {
    _todayTasksSubscription?.cancel();
    _todayTasksSubscription = _firestoreService.getTodayTasksStream(userId).listen(
      (tasks) {
        _todayTasks = tasks;
        notifyListeners();
      },
      onError: (error) {
        _errorMessage = error.toString();
        notifyListeners();
      },
    );
  }

  Future<bool> createTask(TaskModel task) async {
    try {
      await _firestoreService.createTask(task);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> generateWeeklyTasks({
    required PhaseModel currentPhase,
    required UserModel user,
    int? completedMilestones,
  }) async {
    _isGenerating = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _geminiService.generateWeeklyTasks(
        currentPhase: currentPhase,
        user: user,
        completedMilestones: completedMilestones,
      );

      if (!result.isSuccess || result.data == null) {
        _errorMessage = result.errorMessage ?? 'Failed to generate tasks';
        _isGenerating = false;
        notifyListeners();
        return false;
      }

      // Save generated tasks
      for (final task in result.data!) {
        await _firestoreService.createTask(task);
      }

      _isGenerating = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isGenerating = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> generateDailyTasks({
    required UserModel user,
    PhaseModel? currentPhase,
  }) async {
    _isGenerating = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _geminiService.generateDailyTasks(
        user: user,
        pendingTasks: pendingTasks,
        currentPhase: currentPhase,
      );

      if (!result.isSuccess || result.data == null) {
        _errorMessage = result.errorMessage ?? 'Failed to generate tasks';
        _isGenerating = false;
        notifyListeners();
        return false;
      }

      // Save generated tasks
      for (final task in result.data!) {
        await _firestoreService.createTask(task);
      }

      _isGenerating = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isGenerating = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> selectTask(String taskId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _selectedTask = await _firestoreService.getTask(taskId);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateTask(String taskId, Map<String, dynamic> updates) async {
    try {
      await _firestoreService.updateTask(taskId, updates);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleTaskCompletion(String taskId, bool completed) async {
    try {
      await _firestoreService.markTaskComplete(taskId, completed);

      // Update local state for optimistic update
      final index = _tasks.indexWhere((t) => t.id == taskId);
      if (index != -1) {
        _tasks[index] = _tasks[index].copyWith(
          status: completed ? 'completed' : 'todo',
          completedAt: completed ? DateTime.now() : null,
        );
      }

      final todayIndex = _todayTasks.indexWhere((t) => t.id == taskId);
      if (todayIndex != -1) {
        _todayTasks[todayIndex] = _todayTasks[todayIndex].copyWith(
          status: completed ? 'completed' : 'todo',
          completedAt: completed ? DateTime.now() : null,
        );
      }

      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> startTask(String taskId) async {
    return await updateTask(taskId, {'status': 'in_progress'});
  }

  Future<bool> deleteTask(String taskId) async {
    try {
      await _firestoreService.deleteTask(taskId);
      _tasks.removeWhere((t) => t.id == taskId);
      _todayTasks.removeWhere((t) => t.id == taskId);
      if (_selectedTask?.id == taskId) {
        _selectedTask = null;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  List<TaskModel> getTasksByDate(DateTime date) {
    return _tasks.where((task) {
      if (task.dueDate == null) return false;
      return task.dueDate!.year == date.year &&
          task.dueDate!.month == date.month &&
          task.dueDate!.day == date.day;
    }).toList();
  }

  List<TaskModel> getTasksByGoal(String goalId) {
    return _tasks.where((t) => t.goalId == goalId).toList();
  }

  List<TaskModel> getTasksByPriority(String priority) {
    return _tasks.where((t) => t.priority == priority).toList();
  }

  List<TaskModel> getTasksByStatus(String status) {
    return _tasks.where((t) => t.status == status).toList();
  }

  void clearSelection() {
    _selectedTask = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _tasksSubscription?.cancel();
    _todayTasksSubscription?.cancel();
    super.dispose();
  }
}
