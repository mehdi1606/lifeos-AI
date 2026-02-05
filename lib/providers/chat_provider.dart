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
  bool _isTranscribing = false;
  int _recordingDuration = 0;
  String? _errorMessage;
  StreamSubscription? _messagesSubscription;

  // Timer for recording duration display
  Timer? _durationTimer;

  // Getters
  List<MessageModel> get messages => _messages;
  String? get conversationId => _conversationId;
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  bool get isRecording => _isRecording;
  bool get isTranscribing => _isTranscribing;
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
      final userMessage = MessageModel(
        id: _uuid.v4(),
        conversationId: _conversationId!,
        role: 'user',
        content: content,
        timestamp: DateTime.now(),
      );

      await _firestoreService.saveMessage(userMessage);

      final recentMessages = _messages.length > 10
          ? _messages.sublist(_messages.length - 10)
          : _messages;

      final result = await _geminiService.chatWithContext(
        userMessage: content,
        user: user,
        conversationHistory: recentMessages,
        documents: documents,
      );

      if (!result.isSuccess || result.data == null) {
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

  // ==================== VOICE RECORDING (AUDIO ONLY) ====================

  // Store audio file path during recording
  String? _currentAudioPath;

  /// Start audio recording only (no speech-to-text to avoid microphone conflicts)
  Future<bool> startRecording() async {
    try {
      _errorMessage = null;
      _recordingDuration = 0;
      _currentAudioPath = null;

      // Start audio recording
      final audioPath = await _audioService.startRecording();
      if (audioPath == null) {
        _errorMessage = 'Failed to start audio recording. Please check microphone permissions.';
        notifyListeners();
        return false;
      }
      _currentAudioPath = audioPath;
      debugPrint('Audio recording started: $audioPath');

      _isRecording = true;

      // Start duration timer
      _durationTimer?.cancel();
      _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        _recordingDuration++;
        notifyListeners();
      });

      notifyListeners();
      debugPrint('Voice recording started');
      return true;
    } catch (e) {
      debugPrint('Error starting recording: $e');
      _errorMessage = 'Failed to start recording: $e';
      // Clean up if audio was started
      await _audioService.cancelRecording();
      _currentAudioPath = null;
      notifyListeners();
      return false;
    }
  }

  /// Stop recording, save audio message, and send audio directly to Gemini
  Future<bool> stopRecordingAndSend({
    required UserModel user,
    List<DocumentModel>? documents,
  }) async {
    if (_conversationId == null || _userId == null) {
      _errorMessage = 'Chat not initialized';
      notifyListeners();
      return false;
    }

    // Stop timer
    _durationTimer?.cancel();
    _durationTimer = null;

    final audioDuration = _recordingDuration;
    _isRecording = false;
    _isTranscribing = true;
    notifyListeners();

    try {
      // Stop audio recording
      final audioResult = await _audioService.stopRecording();
      debugPrint('Audio recording stopped: $audioResult');

      if (audioResult == null || audioResult['path'] == null) {
        _errorMessage = 'Recording failed. Please try again.';
        _isTranscribing = false;
        _recordingDuration = 0;
        notifyListeners();
        return false;
      }

      final audioFile = File(audioResult['path']);

      // Check if file exists and has content
      if (!await audioFile.exists()) {
        _errorMessage = 'Audio file not found. Please try again.';
        _isTranscribing = false;
        _recordingDuration = 0;
        notifyListeners();
        return false;
      }

      final fileSize = await audioFile.length();
      debugPrint('Audio file size: $fileSize bytes');

      if (fileSize < 1000) {
        _errorMessage = 'Recording too short. Please speak longer.';
        _isTranscribing = false;
        _recordingDuration = 0;
        await audioFile.delete().catchError((_) {});
        notifyListeners();
        return false;
      }

      // Read audio bytes for Gemini
      final audioBytes = await audioFile.readAsBytes();
      debugPrint('Audio bytes read: ${audioBytes.length}');

      _isTranscribing = false;
      _isSending = true;
      _recordingDuration = 0;
      notifyListeners();

      // Upload audio file to Firebase Storage
      String? audioUrl;
      final uploadResult = await _storageService.uploadAudio(
        file: audioFile,
        userId: _userId!,
      );
      if (uploadResult.isSuccess) {
        audioUrl = uploadResult.downloadUrl;
        debugPrint('Audio uploaded: $audioUrl');
      } else {
        debugPrint('Failed to upload audio: ${uploadResult.errorMessage}');
      }

      // Clean up local file after upload
      try {
        await audioFile.delete();
        debugPrint('Local audio file deleted');
      } catch (e) {
        debugPrint('Failed to delete local audio file: $e');
      }

      // Create and save user audio message FIRST
      final userMessage = MessageModel(
        id: _uuid.v4(),
        conversationId: _conversationId!,
        role: 'user',
        content: '', // No text content for audio messages
        timestamp: DateTime.now(),
        messageType: MessageType.audio,
        audioUrl: audioUrl,
        audioDuration: audioDuration,
      );
      await _firestoreService.saveMessage(userMessage);
      debugPrint('User audio message saved to Firestore');

      // Send audio directly to Gemini for processing
      final recentMessages = _messages.length > 10
          ? _messages.sublist(_messages.length - 10)
          : _messages;

      debugPrint('Sending audio to Gemini...');
      final result = await _geminiService.chatWithAudio(
        audioBytes: audioBytes,
        mimeType: 'audio/mp4', // m4a format
        user: user,
        conversationHistory: recentMessages,
        documents: documents,
      );

      if (!result.isSuccess || result.data == null) {
        debugPrint('Gemini error: ${result.errorMessage}');
        final errorMessage = MessageModel(
          id: _uuid.v4(),
          conversationId: _conversationId!,
          role: 'ai',
          content: result.errorMessage ?? 'Sorry, I could not process your voice message. Please try again.',
          timestamp: DateTime.now(),
          isError: true,
        );
        await _firestoreService.saveMessage(errorMessage);

        _isSending = false;
        _currentAudioPath = null;
        notifyListeners();
        return false;
      }

      debugPrint('Gemini response received: ${result.data!.substring(0, 50)}...');

      // Save AI response
      final aiMessage = MessageModel(
        id: _uuid.v4(),
        conversationId: _conversationId!,
        role: 'ai',
        content: result.data!,
        timestamp: DateTime.now(),
      );
      await _firestoreService.saveMessage(aiMessage);
      debugPrint('AI response saved to Firestore');

      _isSending = false;
      _currentAudioPath = null;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error in stopRecordingAndSend: $e');
      _errorMessage = e.toString();
      _isRecording = false;
      _isTranscribing = false;
      _isSending = false;
      _recordingDuration = 0;
      _currentAudioPath = null;
      notifyListeners();
      return false;
    }
  }

  /// Cancel recording
  Future<void> cancelRecording() async {
    try {
      _durationTimer?.cancel();
      _durationTimer = null;
      await _audioService.cancelRecording();

      _isRecording = false;
      _isTranscribing = false;
      _recordingDuration = 0;
      _currentAudioPath = null;
      notifyListeners();
    } catch (e) {
      debugPrint('Error cancelling recording: $e');
    }
  }

  // ==================== CONVERSATION MANAGEMENT ====================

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

      final newConversation = await _firestoreService.getOrCreateConversation(_userId!);
      _conversationId = newConversation?.id;
      _messages = [];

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
    _durationTimer?.cancel();
    _audioService.dispose();
    super.dispose();
  }
}