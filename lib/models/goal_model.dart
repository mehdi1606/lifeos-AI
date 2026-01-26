import 'package:cloud_firestore/cloud_firestore.dart';

class GoalModel {
  final String id;
  final String userId;
  final String title;
  final String description;
  final int timelineMonths;
  final String status; // active, completed, paused
  final double progressPercentage;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? targetDate;
  final String? roadmapId;
  final int currentPhase;
  final List<String> tags;

  GoalModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    this.timelineMonths = 12,
    this.status = 'active',
    this.progressPercentage = 0.0,
    required this.createdAt,
    this.startedAt,
    this.completedAt,
    this.targetDate,
    this.roadmapId,
    this.currentPhase = 1,
    this.tags = const [],
  });

  factory GoalModel.fromJson(Map<String, dynamic> json, String id) {
    return GoalModel(
      id: id,
      userId: json['userId'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      timelineMonths: json['timelineMonths'] ?? 12,
      status: json['status'] ?? 'active',
      progressPercentage: (json['progressPercentage'] ?? 0.0).toDouble(),
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      startedAt: (json['startedAt'] as Timestamp?)?.toDate(),
      completedAt: (json['completedAt'] as Timestamp?)?.toDate(),
      targetDate: (json['targetDate'] as Timestamp?)?.toDate(),
      roadmapId: json['roadmapId'],
      currentPhase: json['currentPhase'] ?? 1,
      tags: List<String>.from(json['tags'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'title': title,
      'description': description,
      'timelineMonths': timelineMonths,
      'status': status,
      'progressPercentage': progressPercentage,
      'createdAt': Timestamp.fromDate(createdAt),
      'startedAt': startedAt != null ? Timestamp.fromDate(startedAt!) : null,
      'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'targetDate': targetDate != null ? Timestamp.fromDate(targetDate!) : null,
      'roadmapId': roadmapId,
      'currentPhase': currentPhase,
      'tags': tags,
    };
  }

  GoalModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    int? timelineMonths,
    String? status,
    double? progressPercentage,
    DateTime? createdAt,
    DateTime? startedAt,
    DateTime? completedAt,
    DateTime? targetDate,
    String? roadmapId,
    int? currentPhase,
    List<String>? tags,
  }) {
    return GoalModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      timelineMonths: timelineMonths ?? this.timelineMonths,
      status: status ?? this.status,
      progressPercentage: progressPercentage ?? this.progressPercentage,
      createdAt: createdAt ?? this.createdAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      targetDate: targetDate ?? this.targetDate,
      roadmapId: roadmapId ?? this.roadmapId,
      currentPhase: currentPhase ?? this.currentPhase,
      tags: tags ?? this.tags,
    );
  }

  bool get isActive => status == 'active';
  bool get isCompleted => status == 'completed';
  bool get isPaused => status == 'paused';

  int get daysRemaining {
    if (targetDate == null) return 0;
    return targetDate!.difference(DateTime.now()).inDays;
  }

  int get monthsRemaining {
    if (targetDate == null) return 0;
    final diff = targetDate!.difference(DateTime.now());
    return (diff.inDays / 30).ceil();
  }

  String get progressText => '${progressPercentage.toStringAsFixed(0)}%';

  String get statusDisplayText {
    switch (status) {
      case 'active':
        return 'Active';
      case 'completed':
        return 'Completed';
      case 'paused':
        return 'Paused';
      default:
        return 'Unknown';
    }
  }

  @override
  String toString() {
    return 'GoalModel(id: $id, title: $title, status: $status)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GoalModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
