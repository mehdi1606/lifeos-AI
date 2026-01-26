import 'dart:async';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../services/firebase/firestore_service.dart';
import '../services/gemini/gemini_service.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';
import '../models/document_model.dart';

class ChatProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final GeminiService _geminiService = GeminiService();
  final Uuid _uuid = const Uuid();

  List<MessageModel> _messages = [];
  String? _conversationId;
  bool _isLoading = false;
  bool _isSending = false;
  String? _errorMessage;
  StreamSubscription? _messagesSubscription;

  List<MessageModel> get messages => _messages;
  String? get conversationId => _conversationId;
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  String? get errorMessage => _errorMessage;

  Future<void> initializeChat(String userId) async {
    _isLoading = true;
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
    super.dispose();
  }
}
