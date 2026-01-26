import 'package:cloud_firestore/cloud_firestore.dart';

class TaskModel {
  final String id;
  final String userId;
  final String? goalId;
  final int? phaseNumber;
  final String title;
  final String description;
  final String priority; // high, medium, low
  final int estimatedMinutes;
  final int? actualMinutes;
  final String status; // todo, in_progress, completed
  final DateTime? dueDate;
  final DateTime? completedAt;
  final DateTime createdAt;
  final List<String> tags;
  final String? notes;
  final bool isRecurring;
  final String? recurringPattern; // daily, weekly, monthly

  TaskModel({
    required this.id,
    required this.userId,
    this.goalId,
    this.phaseNumber,
    required this.title,
    this.description = '',
    this.priority = 'medium',
    this.estimatedMinutes = 30,
    this.actualMinutes,
    this.status = 'todo',
    this.dueDate,
    this.completedAt,
    required this.createdAt,
    this.tags = const [],
    this.notes,
    this.isRecurring = false,
    this.recurringPattern,
  });

  factory TaskModel.fromJson(Map<String, dynamic> json, String id) {
    return TaskModel(
      id: id,
      userId: json['userId'] ?? '',
      goalId: json['goalId'],
      phaseNumber: json['phaseNumber'],
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      priority: json['priority'] ?? 'medium',
      estimatedMinutes: json['estimatedMinutes'] ?? 30,
      actualMinutes: json['actualMinutes'],
      status: json['status'] ?? 'todo',
      dueDate: (json['dueDate'] as Timestamp?)?.toDate(),
      completedAt: (json['completedAt'] as Timestamp?)?.toDate(),
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      tags: List<String>.from(json['tags'] ?? []),
      notes: json['notes'],
      isRecurring: json['isRecurring'] ?? false,
      recurringPattern: json['recurringPattern'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'goalId': goalId,
      'phaseNumber': phaseNumber,
      'title': title,
      'description': description,
      'priority': priority,
      'estimatedMinutes': estimatedMinutes,
      'actualMinutes': actualMinutes,
      'status': status,
      'dueDate': dueDate != null ? Timestamp.fromDate(dueDate!) : null,
      'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'createdAt': Timestamp.fromDate(createdAt),
      'tags': tags,
      'notes': notes,
      'isRecurring': isRecurring,
      'recurringPattern': recurringPattern,
    };
  }

  TaskModel copyWith({
    String? id,
    String? userId,
    String? goalId,
    int? phaseNumber,
    String? title,
    String? description,
    String? priority,
    int? estimatedMinutes,
    int? actualMinutes,
    String? status,
    DateTime? dueDate,
    DateTime? completedAt,
    DateTime? createdAt,
    List<String>? tags,
    String? notes,
    bool? isRecurring,
    String? recurringPattern,
  }) {
    return TaskModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      goalId: goalId ?? this.goalId,
      phaseNumber: phaseNumber ?? this.phaseNumber,
      title: title ?? this.title,
      description: description ?? this.description,
      priority: priority ?? this.priority,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      actualMinutes: actualMinutes ?? this.actualMinutes,
      status: status ?? this.status,
      dueDate: dueDate ?? this.dueDate,
      completedAt: completedAt ?? this.completedAt,
      createdAt: createdAt ?? this.createdAt,
      tags: tags ?? this.tags,
      notes: notes ?? this.notes,
      isRecurring: isRecurring ?? this.isRecurring,
      recurringPattern: recurringPattern ?? this.recurringPattern,
    );
  }

  bool get isTodo => status == 'todo';
  bool get isInProgress => status == 'in_progress';
  bool get isCompleted => status == 'completed';

  bool get isHighPriority => priority == 'high';
  bool get isMediumPriority => priority == 'medium';
  bool get isLowPriority => priority == 'low';

  bool get isOverdue {
    if (dueDate == null || isCompleted) return false;
    return DateTime.now().isAfter(dueDate!);
  }

  bool get isDueToday {
    if (dueDate == null) return false;
    final now = DateTime.now();
    return dueDate!.year == now.year &&
        dueDate!.month == now.month &&
        dueDate!.day == now.day;
  }

  bool get isDueTomorrow {
    if (dueDate == null) return false;
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    return dueDate!.year == tomorrow.year &&
        dueDate!.month == tomorrow.month &&
        dueDate!.day == tomorrow.day;
  }

  String get estimatedTimeText {
    if (estimatedMinutes < 60) {
      return '${estimatedMinutes}m';
    }
    final hours = estimatedMinutes ~/ 60;
    final minutes = estimatedMinutes % 60;
    if (minutes == 0) {
      return '${hours}h';
    }
    return '${hours}h ${minutes}m';
  }

  String get priorityDisplayText {
    switch (priority) {
      case 'high':
        return 'High';
      case 'medium':
        return 'Medium';
      case 'low':
        return 'Low';
      default:
        return 'Medium';
    }
  }

  String get statusDisplayText {
    switch (status) {
      case 'todo':
        return 'To Do';
      case 'in_progress':
        return 'In Progress';
      case 'completed':
        return 'Completed';
      default:
        return 'To Do';
    }
  }

  @override
  String toString() {
    return 'TaskModel(id: $id, title: $title, status: $status)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TaskModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
