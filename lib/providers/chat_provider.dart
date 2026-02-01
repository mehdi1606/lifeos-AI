import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../services/firebase/firestore_service.dart';
import '../services/firebase/storage_service.dart';
import '../services/gemini/gemini_service.dart';
import '../services/audio/audio_service.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';
import '../models/document_model.dart';

class ChatProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final StorageService _storageService = StorageService();
  final GeminiService _geminiService = GeminiService();
  final AudioService _audioService = AudioService();
  final Uuid _uuid = const Uuid();

  List<MessageModel> _messages = [];
  String? _conversationId;
  String? _userId;
  bool _isLoading = false;
  bool _isSending = false;
  bool _isRecording = false;
  int _recordingDuration = 0;
  String? _errorMessage;
  StreamSubscription? _messagesSubscription;
  StreamSubscription? _recordingDurationSubscription;

  List<MessageModel> get messages => _messages;
  String? get conversationId => _conversationId;
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  bool get isRecording => _isRecording;
  int get recordingDuration => _recordingDuration;
  String? get errorMessage => _errorMessage;
  AudioService get audioService => _audioService;

  Future<void> initializeChat(String userId) async {
    _isLoading = true;
    _userId = userId;
    notifyListeners();

    try {
      // Get or create conversation
      final conversation = await _firestoreService.getOrCreateConversation(userId);
      _conversationId = conversation?.id;

      if (_conversationId != null) {
        // Load messages
        _messagesSubscription?.cancel();
        _messagesSubscription =
            _firestoreService.getMessagesStream(_conversationId!).listen(
          (messages) {
            _messages = messages;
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

      // Listen to recording duration
      _recordingDurationSubscription?.cancel();
      _recordingDurationSubscription = _audioService.recordingDurationStream.listen(
        (duration) {
          _recordingDuration = duration;
          notifyListeners();
        },
      );
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> sendMessage({
    required String content,
    required UserModel user,
    List<DocumentModel>? documents,
  }) async {
    if (_conversationId == null) {
      _errorMessage = 'Chat not initialized';
      notifyListeners();
      return false;
    }

    _isSending = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Create and save user message
      final userMessage = MessageModel(
        id: _uuid.v4(),
        conversationId: _conversationId!,
        role: 'user',
        content: content,
        timestamp: DateTime.now(),
      );

      await _firestoreService.saveMessage(userMessage);

      // Get last 10 messages for context
      final recentMessages = _messages.length > 10
          ? _messages.sublist(_messages.length - 10)
          : _messages;

      // Get AI response
      final result = await _geminiService.chatWithContext(
        userMessage: content,
        user: user,
        conversationHistory: recentMessages,
        documents: documents,
      );

      if (!result.isSuccess || result.data == null) {
        // Save error message
        final errorMessage = MessageModel(
          id: _uuid.v4(),
          conversationId: _conversationId!,
          role: 'ai',
          content: result.errorMessage ?? 'Sorry, I encountered an error. Please try again.',
          timestamp: DateTime.now(),
          isError: true,
        );
        await _firestoreService.saveMessage(errorMessage);

        _isSending = false;
        notifyListeners();
        return false;
      }

      // Save AI response
      final aiMessage = MessageModel(
        id: _uuid.v4(),
        conversationId: _conversationId!,
        role: 'ai',
        content: result.data!,
        timestamp: DateTime.now(),
      );

      await _firestoreService.saveMessage(aiMessage);

      _isSending = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isSending = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> sendQuickAction({
    required String action,
    required UserModel user,
    String? context,
    List<DocumentModel>? documents,
  }) async {
    String message;

    switch (action.toLowerCase()) {
      case 'explain':
        message = context != null
            ? 'Please explain this in more detail: $context'
            : 'Can you explain the last topic we discussed in more detail?';
        break;
      case 'summarize':
        message = context != null
            ? 'Please summarize this: $context'
            : 'Can you give me a summary of what we\'ve discussed?';
        break;
      case 'help':
        message = 'What can you help me with? Give me some suggestions based on my goals and progress.';
        break;
      case 'motivate':
        message = 'I need some motivation. Can you encourage me based on my progress?';
        break;
      case 'daily_tasks':
        message = 'What should I focus on today to make progress on my goals?';
        break;
      default:
        message = action;
    }

    return await sendMessage(
      content: message,
      user: user,
      documents: documents,
    );
  }

  // Audio message methods
  Future<bool> startRecording() async {
    final path = await _audioService.startRecording();
    if (path != null) {
      _isRecording = true;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> stopRecordingAndSend({
    required UserModel user,
    List<DocumentModel>? documents,
  }) async {
    if (_conversationId == null) {
      _errorMessage = 'Chat not initialized';
      notifyListeners();
      return false;
    }

    _isSending = true;
    _isRecording = false;
    notifyListeners();

    try {
      final result = await _audioService.stopRecording();
      if (result == null) {
        _isSending = false;
        _errorMessage = 'Recording failed';
        notifyListeners();
        return false;
      }

      final filePath = result['path'] as String;
      final duration = result['duration'] as int;

      // Upload audio to Firebase Storage
      final file = File(filePath);
      final uploadResult = await _storageService.uploadAudio(
        file: file,
        userId: user.id,
      );

      if (!uploadResult.isSuccess || uploadResult.downloadUrl == null) {
        _isSending = false;
        _errorMessage = uploadResult.errorMessage ?? 'Failed to upload audio';
        notifyListeners();
        return false;
      }

      final audioUrl = uploadResult.downloadUrl!;

      // Create and save audio message
      final userMessage = MessageModel(
        id: _uuid.v4(),
        conversationId: _conversationId!,
        role: 'user',
        content: '[Audio Message]',
        timestamp: DateTime.now(),
        messageType: MessageType.audio,
        audioUrl: audioUrl,
        audioDuration: duration,
      );

      await _firestoreService.saveMessage(userMessage);

      // Generate AI response about the audio
      final aiResponse = MessageModel(
        id: _uuid.v4(),
        conversationId: _conversationId!,
        role: 'ai',
        content: 'I received your audio message (${_audioService.formatDuration(duration)}). While I cannot listen to audio directly, feel free to describe what you said or ask any questions in text, and I\'ll be happy to help!',
        timestamp: DateTime.now(),
      );

      await _firestoreService.saveMessage(aiResponse);

      // Delete local file
      await file.delete();

      _isSending = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isSending = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> cancelRecording() async {
    await _audioService.cancelRecording();
    _isRecording = false;
    _recordingDuration = 0;
    notifyListeners();
  }

  // Delete conversation methods
  Future<bool> deleteConversation() async {
    if (_conversationId == null || _userId == null) {
      _errorMessage = 'No conversation to delete';
      notifyListeners();
      return false;
    }

    try {
      _isLoading = true;
      notifyListeners();

      await _firestoreService.deleteConversation(_conversationId!);

      // Create a new conversation
      final newConversation = await _firestoreService.getOrCreateConversation(_userId!);
      _conversationId = newConversation?.id;
      _messages = [];

      // Re-subscribe to messages
      if (_conversationId != null) {
        _messagesSubscription?.cancel();
        _messagesSubscription =
            _firestoreService.getMessagesStream(_conversationId!).listen(
          (messages) {
            _messages = messages;
            notifyListeners();
          },
        );
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> clearChat() async {
    if (_conversationId == null) {
      _errorMessage = 'No conversation to clear';
      notifyListeners();
      return false;
    }

    try {
      _isLoading = true;
      notifyListeners();

      await _firestoreService.clearConversationMessages(_conversationId!);
      _messages = [];

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void clearMessages() {
    _messages = [];
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _messagesSubscription?.cancel();
    _recordingDurationSubscription?.cancel();
    _audioService.dispose();
    super.dispose();
  }
}
