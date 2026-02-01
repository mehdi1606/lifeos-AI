import 'package:cloud_firestore/cloud_firestore.dart';

enum MessageType { text, audio }

class MessageModel {
  final String id;
  final String conversationId;
  final String role; // user, ai
  final String content;
  final DateTime timestamp;
  final List<String>? attachments;
  final Map<String, dynamic>? metadata;
  final bool isError;
  final MessageType messageType;
  final String? audioUrl;
  final int? audioDuration; // in seconds

  MessageModel({
    required this.id,
    required this.conversationId,
    required this.role,
    required this.content,
    required this.timestamp,
    this.attachments,
    this.metadata,
    this.isError = false,
    this.messageType = MessageType.text,
    this.audioUrl,
    this.audioDuration,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json, String id) {
    return MessageModel(
      id: id,
      conversationId: json['conversationId'] ?? '',
      role: json['role'] ?? 'user',
      content: json['content'] ?? '',
      timestamp: (json['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      attachments: json['attachments'] != null
          ? List<String>.from(json['attachments'])
          : null,
      metadata: json['metadata'],
      isError: json['isError'] ?? false,
      messageType: json['messageType'] == 'audio' ? MessageType.audio : MessageType.text,
      audioUrl: json['audioUrl'],
      audioDuration: json['audioDuration'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'conversationId': conversationId,
      'role': role,
      'content': content,
      'timestamp': Timestamp.fromDate(timestamp),
      'attachments': attachments,
      'metadata': metadata,
      'isError': isError,
      'messageType': messageType == MessageType.audio ? 'audio' : 'text',
      'audioUrl': audioUrl,
      'audioDuration': audioDuration,
    };
  }

  MessageModel copyWith({
    String? id,
    String? conversationId,
    String? role,
    String? content,
    DateTime? timestamp,
    List<String>? attachments,
    Map<String, dynamic>? metadata,
    bool? isError,
    MessageType? messageType,
    String? audioUrl,
    int? audioDuration,
  }) {
    return MessageModel(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      role: role ?? this.role,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      attachments: attachments ?? this.attachments,
      metadata: metadata ?? this.metadata,
      isError: isError ?? this.isError,
      messageType: messageType ?? this.messageType,
      audioUrl: audioUrl ?? this.audioUrl,
      audioDuration: audioDuration ?? this.audioDuration,
    );
  }

  bool get isAudio => messageType == MessageType.audio;

  bool get isUser => role == 'user';
  bool get isAi => role == 'ai';

  @override
  String toString() {
    return 'MessageModel(id: $id, role: $role, content: ${content.length > 50 ? '${content.substring(0, 50)}...' : content})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MessageModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

class ConversationModel {
  final String id;
  final String userId;
  final String? title;
  final DateTime createdAt;
  final DateTime lastMessageAt;
  final int messageCount;

  ConversationModel({
    required this.id,
    required this.userId,
    this.title,
    required this.createdAt,
    required this.lastMessageAt,
    this.messageCount = 0,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> json, String id) {
    return ConversationModel(
      id: id,
      userId: json['userId'] ?? '',
      title: json['title'],
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastMessageAt: (json['lastMessageAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      messageCount: json['messageCount'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'title': title,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastMessageAt': Timestamp.fromDate(lastMessageAt),
      'messageCount': messageCount,
    };
  }

  ConversationModel copyWith({
    String? id,
    String? userId,
    String? title,
    DateTime? createdAt,
    DateTime? lastMessageAt,
    int? messageCount,
  }) {
    return ConversationModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      messageCount: messageCount ?? this.messageCount,
    );
  }

  @override
  String toString() {
    return 'ConversationModel(id: $id, title: $title, messageCount: $messageCount)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ConversationModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
