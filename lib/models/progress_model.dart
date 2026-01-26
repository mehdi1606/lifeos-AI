import 'package:cloud_firestore/cloud_firestore.dart';

class ProgressModel {
  final String id;
  final String userId;
  final DateTime date;
  final int tasksCompleted;
  final int tasksPlanned;
  final int minutesSpent;
  final int streak;
  final Map<String, int> tasksByCategory;
  final Map<String, int> timeByCategory;
  final List<String>? completedGoalIds;
  final List<String>? completedMilestones;

  ProgressModel({
    required this.id,
    required this.userId,
    required this.date,
    this.tasksCompleted = 0,
    this.tasksPlanned = 0,
    this.minutesSpent = 0,
    this.streak = 0,
    this.tasksByCategory = const {},
    this.timeByCategory = const {},
    this.completedGoalIds,
    this.completedMilestones,
  });

  factory ProgressModel.fromJson(Map<String, dynamic> json, String id) {
    return ProgressModel(
      id: id,
      userId: json['userId'] ?? '',
      date: (json['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      tasksCompleted: json['tasksCompleted'] ?? 0,
      tasksPlanned: json['tasksPlanned'] ?? 0,
      minutesSpent: json['minutesSpent'] ?? 0,
      streak: json['streak'] ?? 0,
      tasksByCategory: Map<String, int>.from(json['tasksByCategory'] ?? {}),
      timeByCategory: Map<String, int>.from(json['timeByCategory'] ?? {}),
      completedGoalIds: json['completedGoalIds'] != null
          ? List<String>.from(json['completedGoalIds'])
          : null,
      completedMilestones: json['completedMilestones'] != null
          ? List<String>.from(json['completedMilestones'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'date': Timestamp.fromDate(date),
      'tasksCompleted': tasksCompleted,
      'tasksPlanned': tasksPlanned,
      'minutesSpent': minutesSpent,
      'streak': streak,
      'tasksByCategory': tasksByCategory,
      'timeByCategory': timeByCategory,
      'completedGoalIds': completedGoalIds,
      'completedMilestones': completedMilestones,
    };
  }

  ProgressModel copyWith({
    String? id,
    String? userId,
    DateTime? date,
    int? tasksCompleted,
    int? tasksPlanned,
    int? minutesSpent,
    int? streak,
    Map<String, int>? tasksByCategory,
    Map<String, int>? timeByCategory,
    List<String>? completedGoalIds,
    List<String>? completedMilestones,
  }) {
    return ProgressModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      date: date ?? this.date,
      tasksCompleted: tasksCompleted ?? this.tasksCompleted,
      tasksPlanned: tasksPlanned ?? this.tasksPlanned,
      minutesSpent: minutesSpent ?? this.minutesSpent,
      streak: streak ?? this.streak,
      tasksByCategory: tasksByCategory ?? this.tasksByCategory,
      timeByCategory: timeByCategory ?? this.timeByCategory,
      completedGoalIds: completedGoalIds ?? this.completedGoalIds,
      completedMilestones: completedMilestones ?? this.completedMilestones,
    );
  }

  double get completionRate {
    if (tasksPlanned == 0) return 0;
    return tasksCompleted / tasksPlanned;
  }

  String get completionPercentageText {
    return '${(completionRate * 100).toStringAsFixed(0)}%';
  }

  String get timeSpentText {
    if (minutesSpent < 60) {
      return '${minutesSpent}m';
    }
    final hours = minutesSpent ~/ 60;
    final minutes = minutesSpent % 60;
    if (minutes == 0) {
      return '${hours}h';
    }
    return '${hours}h ${minutes}m';
  }

  @override
  String toString() {
    return 'ProgressModel(id: $id, date: $date, tasksCompleted: $tasksCompleted/$tasksPlanned)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ProgressModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

class WeeklyProgress {
  final DateTime weekStart;
  final DateTime weekEnd;
  final List<ProgressModel> dailyProgress;
  final int totalTasksCompleted;
  final int totalTasksPlanned;
  final int totalMinutesSpent;
  final double averageCompletionRate;
  final int maxStreak;

  WeeklyProgress({
    required this.weekStart,
    required this.weekEnd,
    required this.dailyProgress,
    required this.totalTasksCompleted,
    required this.totalTasksPlanned,
    required this.totalMinutesSpent,
    required this.averageCompletionRate,
    required this.maxStreak,
  });

  factory WeeklyProgress.fromDailyProgress(List<ProgressModel> dailyProgress) {
    if (dailyProgress.isEmpty) {
      final now = DateTime.now();
      return WeeklyProgress(
        weekStart: now,
        weekEnd: now,
        dailyProgress: [],
        totalTasksCompleted: 0,
        totalTasksPlanned: 0,
        totalMinutesSpent: 0,
        averageCompletionRate: 0,
        maxStreak: 0,
      );
    }

    dailyProgress.sort((a, b) => a.date.compareTo(b.date));

    int totalCompleted = 0;
    int totalPlanned = 0;
    int totalMinutes = 0;
    int maxStreak = 0;

    for (final progress in dailyProgress) {
      totalCompleted += progress.tasksCompleted;
      totalPlanned += progress.tasksPlanned;
      totalMinutes += progress.minutesSpent;
      if (progress.streak > maxStreak) {
        maxStreak = progress.streak;
      }
    }

    return WeeklyProgress(
      weekStart: dailyProgress.first.date,
      weekEnd: dailyProgress.last.date,
      dailyProgress: dailyProgress,
      totalTasksCompleted: totalCompleted,
      totalTasksPlanned: totalPlanned,
      totalMinutesSpent: totalMinutes,
      averageCompletionRate: totalPlanned > 0 ? totalCompleted / totalPlanned : 0,
      maxStreak: maxStreak,
    );
  }

  String get totalTimeSpentText {
    if (totalMinutesSpent < 60) {
      return '${totalMinutesSpent}m';
    }
    final hours = totalMinutesSpent ~/ 60;
    final minutes = totalMinutesSpent % 60;
    if (minutes == 0) {
      return '${hours}h';
    }
    return '${hours}h ${minutes}m';
  }

  String get completionPercentageText {
    return '${(averageCompletionRate * 100).toStringAsFixed(0)}%';
  }
}
