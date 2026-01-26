import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id;
  final String email;
  final String name;
  final String? profession;
  final String? photoUrl;
  final String? bio;
  final int availableTimePerDay; // in minutes
  final DateTime createdAt;
  final DateTime? lastLoginAt;
  final Map<String, dynamic> preferences;
  final bool onboardingCompleted;
  final String? mainGoal;

  UserModel({
    required this.id,
    required this.email,
    required this.name,
    this.profession,
    this.photoUrl,
    this.bio,
    this.availableTimePerDay = 60,
    required this.createdAt,
    this.lastLoginAt,
    this.preferences = const {},
    this.onboardingCompleted = false,
    this.mainGoal,
  });

  factory UserModel.fromJson(Map<String, dynamic> json, String id) {
    return UserModel(
      id: id,
      email: json['email'] ?? '',
      name: json['name'] ?? '',
      profession: json['profession'],
      photoUrl: json['photoUrl'],
      bio: json['bio'],
      availableTimePerDay: json['availableTimePerDay'] ?? 60,
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastLoginAt: (json['lastLoginAt'] as Timestamp?)?.toDate(),
      preferences: Map<String, dynamic>.from(json['preferences'] ?? {}),
      onboardingCompleted: json['onboardingCompleted'] ?? false,
      mainGoal: json['mainGoal'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'name': name,
      'profession': profession,
      'photoUrl': photoUrl,
      'bio': bio,
      'availableTimePerDay': availableTimePerDay,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastLoginAt': lastLoginAt != null ? Timestamp.fromDate(lastLoginAt!) : null,
      'preferences': preferences,
      'onboardingCompleted': onboardingCompleted,
      'mainGoal': mainGoal,
    };
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? name,
    String? profession,
    String? photoUrl,
    String? bio,
    int? availableTimePerDay,
    DateTime? createdAt,
    DateTime? lastLoginAt,
    Map<String, dynamic>? preferences,
    bool? onboardingCompleted,
    String? mainGoal,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      profession: profession ?? this.profession,
      photoUrl: photoUrl ?? this.photoUrl,
      bio: bio ?? this.bio,
      availableTimePerDay: availableTimePerDay ?? this.availableTimePerDay,
      createdAt: createdAt ?? this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      preferences: preferences ?? this.preferences,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      mainGoal: mainGoal ?? this.mainGoal,
    );
  }

  String get firstName => name.split(' ').first;

  String get initials {
    final parts = name.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  String get availableTimeFormatted {
    final hours = availableTimePerDay ~/ 60;
    final minutes = availableTimePerDay % 60;
    if (hours > 0 && minutes > 0) {
      return '${hours}h ${minutes}m';
    } else if (hours > 0) {
      return '${hours}h';
    } else {
      return '${minutes}m';
    }
  }

  @override
  String toString() {
    return 'UserModel(id: $id, email: $email, name: $name)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
