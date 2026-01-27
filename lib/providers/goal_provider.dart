import 'dart:async';
import 'package:flutter/material.dart';
import '../services/firebase/firestore_service.dart';
import '../services/gemini/gemini_service.dart';
import '../models/goal_model.dart';
import '../models/roadmap_model.dart';
import '../models/user_model.dart';
import '../models/document_model.dart';

class GoalProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final GeminiService _geminiService = GeminiService();

  List<GoalModel> _goals = [];
  GoalModel? _selectedGoal;
  RoadmapModel? _selectedRoadmap;
  bool _isLoading = false;
  bool _isGenerating = false;
  String? _errorMessage;
  String? _generatingMessage;
  StreamSubscription? _goalsSubscription;

  List<GoalModel> get goals => _goals;
  List<GoalModel> get activeGoals => _goals.where((g) => g.status == 'active').toList();
  List<GoalModel> get completedGoals => _goals.where((g) => g.status == 'completed').toList();
  GoalModel? get selectedGoal => _selectedGoal;
  RoadmapModel? get selectedRoadmap => _selectedRoadmap;
  bool get isLoading => _isLoading;
  bool get isGenerating => _isGenerating;
  String? get errorMessage => _errorMessage;
  String? get generatingMessage => _generatingMessage;

  void loadGoals(String userId) {
    _goalsSubscription?.cancel();
    _goalsSubscription = _firestoreService.getGoalsStream(userId).listen(
      (goals) {
        _goals = goals;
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

  Future<bool> createGoalWithRoadmap({
    required String goalText,
    required UserModel user,
    List<DocumentModel>? documents,
    int? timelineMonths,
  }) async {
    _isGenerating = true;
    _errorMessage = null;
    _generatingMessage = 'Analyzing your profile...';
    notifyListeners();

    try {
      // Update generating message
      await Future.delayed(const Duration(milliseconds: 500));
      _generatingMessage = 'Reading your documents...';
      notifyListeners();

      await Future.delayed(const Duration(milliseconds: 500));
      _generatingMessage = 'Creating personalized roadmap...';
      notifyListeners();

      // Generate roadmap using Gemini
      final roadmapResult = await _geminiService.analyzeGoalAndCreateRoadmap(
        goalText: goalText,
        documents: documents,
        timelineMonths: timelineMonths,
      );

      if (!roadmapResult.isSuccess || roadmapResult.data == null) {
        _errorMessage = roadmapResult.errorMessage ?? 'Failed to generate roadmap';
        _isGenerating = false;
        notifyListeners();
        return false;
      }

      final generatedRoadmap = roadmapResult.data!;

      // Create goal
      final goal = GoalModel(
        id: '',
        userId: user.id,
        title: generatedRoadmap.title.isNotEmpty ? generatedRoadmap.title : goalText,
        description: goalText,
        timelineMonths: generatedRoadmap.totalDurationMonths,
        status: 'active',
        createdAt: DateTime.now(),
        progressPercentage: 0,
      );

      _generatingMessage = 'Saving your goal...';
      notifyListeners();

      // Save goal to Firestore
      final goalId = await _firestoreService.createGoal(goal);

      // Save roadmap to Firestore
      final roadmapToSave = generatedRoadmap.copyWith(goalId: goalId);
      await _firestoreService.createRoadmap(roadmapToSave);

      _isGenerating = false;
      _generatingMessage = null;
      notifyListeners();

      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isGenerating = false;
      _generatingMessage = null;
      notifyListeners();
      return false;
    }
  }

  Future<void> selectGoal(String goalId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _selectedGoal = await _firestoreService.getGoal(goalId);
      if (_selectedGoal != null) {
        _selectedRoadmap = await _firestoreService.getRoadmap(goalId);
      }
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadRoadmap(String goalId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _selectedRoadmap = await _firestoreService.getRoadmap(goalId);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateGoal(String goalId, Map<String, dynamic> updates) async {
    try {
      await _firestoreService.updateGoal(goalId, updates);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateMilestoneStatus(
    String roadmapId,
    int phaseIndex,
    int milestoneIndex,
    bool completed,
  ) async {
    if (_selectedRoadmap == null) return false;

    try {
      // Update local state first for optimistic update
      final updatedPhases = List<PhaseModel>.from(_selectedRoadmap!.phases);
      final phase = updatedPhases[phaseIndex];

      // Create updated milestones list with completion status
      final updatedMilestones = List<MilestoneModel>.from(phase.milestones);
      updatedMilestones[milestoneIndex] = updatedMilestones[milestoneIndex].copyWith(
        isCompleted: completed,
        completedAt: completed ? DateTime.now() : null,
      );

      // Calculate new phase progress
      final completedCount = updatedMilestones.where((m) => m.isCompleted).length;

      // Update phase status based on completion
      String newStatus = phase.status;
      if (completedCount == phase.milestones.length) {
        newStatus = 'completed';
      } else if (completedCount > 0) {
        newStatus = 'in_progress';
      } else {
        newStatus = 'not_started';
      }

      updatedPhases[phaseIndex] = phase.copyWith(
        status: newStatus,
        milestones: updatedMilestones,
      );

      // Calculate overall progress
      final totalMilestones = updatedPhases.fold<int>(
        0,
        (sum, p) => sum + p.milestones.length,
      );
      final totalCompleted = updatedPhases.fold<int>(
        0,
        (sum, p) => sum + p.completedMilestones,
      );
      final progressPercentage = totalMilestones > 0
          ? (totalCompleted / totalMilestones * 100).round().toDouble()
          : 0.0;

      // Update Firestore
      await _firestoreService.updateRoadmap(roadmapId, {
        'phases': updatedPhases.map((p) => p.toJson()).toList(),
      });

      // Update goal progress
      if (_selectedGoal != null) {
        await _firestoreService.updateGoal(_selectedGoal!.id, {
          'progressPercentage': progressPercentage,
        });
      }

      _selectedRoadmap = _selectedRoadmap!.copyWith(phases: updatedPhases);
      notifyListeners();

      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteGoal(String goalId) async {
    try {
      await _firestoreService.deleteGoal(goalId);
      _goals.removeWhere((g) => g.id == goalId);
      if (_selectedGoal?.id == goalId) {
        _selectedGoal = null;
        _selectedRoadmap = null;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  void clearSelection() {
    _selectedGoal = null;
    _selectedRoadmap = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _goalsSubscription?.cancel();
    super.dispose();
  }
}
