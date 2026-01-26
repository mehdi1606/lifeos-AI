import 'package:cloud_firestore/cloud_firestore.dart';

class RoadmapModel {
  final String id;
  final String goalId;
  final String userId;
  final String title;
  final String description;
  final int totalDurationMonths;
  final List<PhaseModel> phases;
  final DateTime createdAt;
  final DateTime? updatedAt;

  RoadmapModel({
    required this.id,
    required this.goalId,
    required this.userId,
    required this.title,
    this.description = '',
    required this.totalDurationMonths,
    required this.phases,
    required this.createdAt,
    this.updatedAt,
  });

  factory RoadmapModel.fromJson(Map<String, dynamic> json, String id) {
    final phasesData = json['phases'] as List<dynamic>? ?? [];
    return RoadmapModel(
      id: id,
      goalId: json['goalId'] ?? '',
      userId: json['userId'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      totalDurationMonths: json['totalDurationMonths'] ?? 12,
      phases: phasesData.map((p) => PhaseModel.fromJson(p)).toList(),
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (json['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'goalId': goalId,
      'userId': userId,
      'title': title,
      'description': description,
      'totalDurationMonths': totalDurationMonths,
      'phases': phases.map((p) => p.toJson()).toList(),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  RoadmapModel copyWith({
    String? id,
    String? goalId,
    String? userId,
    String? title,
    String? description,
    int? totalDurationMonths,
    List<PhaseModel>? phases,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return RoadmapModel(
      id: id ?? this.id,
      goalId: goalId ?? this.goalId,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      totalDurationMonths: totalDurationMonths ?? this.totalDurationMonths,
      phases: phases ?? this.phases,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  int get totalPhases => phases.length;

  int get completedPhases => phases.where((p) => p.isCompleted).length;

  PhaseModel? get currentPhase {
    try {
      return phases.firstWhere((p) => p.isInProgress);
    } catch (_) {
      try {
        return phases.firstWhere((p) => p.isNotStarted);
      } catch (_) {
        return phases.isNotEmpty ? phases.last : null;
      }
    }
  }

  double get progressPercentage {
    if (phases.isEmpty) return 0.0;

    int totalMilestones = 0;
    int completedMilestones = 0;

    for (final phase in phases) {
      totalMilestones += phase.milestones.length;
      completedMilestones += phase.milestones.where((m) => m.isCompleted).length;
    }

    if (totalMilestones == 0) return 0.0;
    return (completedMilestones / totalMilestones) * 100;
  }

  @override
  String toString() {
    return 'RoadmapModel(id: $id, goalId: $goalId, phases: ${phases.length})';
  }
}

class PhaseModel {
  final int number;
  final String title;
  final String description;
  final int durationMonths;
  final String status; // not_started, in_progress, completed
  final List<MilestoneModel> milestones;
  final DateTime? startDate;
  final DateTime? endDate;

  PhaseModel({
    required this.number,
    required this.title,
    this.description = '',
    required this.durationMonths,
    this.status = 'not_started',
    required this.milestones,
    this.startDate,
    this.endDate,
  });

  factory PhaseModel.fromJson(Map<String, dynamic> json) {
    final milestonesData = json['milestones'];
    List<MilestoneModel> milestones = [];

    if (milestonesData is List) {
      milestones = milestonesData.map((m) {
        if (m is String) {
          return MilestoneModel(title: m);
        } else if (m is Map<String, dynamic>) {
          return MilestoneModel.fromJson(m);
        }
        return MilestoneModel(title: m.toString());
      }).toList();
    }

    return PhaseModel(
      number: json['number'] ?? 1,
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      durationMonths: json['durationMonths'] ?? json['duration_months'] ?? 3,
      status: json['status'] ?? 'not_started',
      milestones: milestones,
      startDate: json['startDate'] != null
          ? (json['startDate'] as Timestamp).toDate()
          : null,
      endDate: json['endDate'] != null
          ? (json['endDate'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'number': number,
      'title': title,
      'description': description,
      'durationMonths': durationMonths,
      'status': status,
      'milestones': milestones.map((m) => m.toJson()).toList(),
      'startDate': startDate != null ? Timestamp.fromDate(startDate!) : null,
      'endDate': endDate != null ? Timestamp.fromDate(endDate!) : null,
    };
  }

  PhaseModel copyWith({
    int? number,
    String? title,
    String? description,
    int? durationMonths,
    String? status,
    List<MilestoneModel>? milestones,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return PhaseModel(
      number: number ?? this.number,
      title: title ?? this.title,
      description: description ?? this.description,
      durationMonths: durationMonths ?? this.durationMonths,
      status: status ?? this.status,
      milestones: milestones ?? this.milestones,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
    );
  }

  bool get isNotStarted => status == 'not_started';
  bool get isInProgress => status == 'in_progress';
  bool get isCompleted => status == 'completed';

  int get completedMilestones => milestones.where((m) => m.isCompleted).length;
  int get totalMilestones => milestones.length;

  double get progressPercentage {
    if (milestones.isEmpty) return 0.0;
    return (completedMilestones / totalMilestones) * 100;
  }

  String get durationText {
    if (durationMonths == 1) {
      return '1 month';
    }
    return '$durationMonths months';
  }
}

class MilestoneModel {
  final String id;
  final String title;
  final String? description;
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime? dueDate;

  MilestoneModel({
    String? id,
    required this.title,
    this.description,
    this.isCompleted = false,
    this.completedAt,
    this.dueDate,
  }) : id = id ?? DateTime.now().millisecondsSinceEpoch.toString();

  factory MilestoneModel.fromJson(Map<String, dynamic> json) {
    return MilestoneModel(
      id: json['id'],
      title: json['title'] ?? '',
      description: json['description'],
      isCompleted: json['isCompleted'] ?? false,
      completedAt: json['completedAt'] != null
          ? (json['completedAt'] as Timestamp).toDate()
          : null,
      dueDate: json['dueDate'] != null
          ? (json['dueDate'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'isCompleted': isCompleted,
      'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'dueDate': dueDate != null ? Timestamp.fromDate(dueDate!) : null,
    };
  }

  MilestoneModel copyWith({
    String? id,
    String? title,
    String? description,
    bool? isCompleted,
    DateTime? completedAt,
    DateTime? dueDate,
  }) {
    return MilestoneModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
      dueDate: dueDate ?? this.dueDate,
    );
  }
}
