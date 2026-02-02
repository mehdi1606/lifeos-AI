import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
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
  final SpeechToText _speechToText = SpeechToText();
  final Uuid _uuid = const Uuid();

  List<MessageModel> _messages = [];
  String? _conversationId;
  String? _userId;
  bool _isLoading = false;
  bool _isSending = false;
  bool _isRecording = false;
  bool _isTranscribing = false;
  bool _speechEnabled = false;
  int _recordingDuration = 0;
  String _currentTranscription = '';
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
  String get currentTranscription => _currentTranscription;
  String? get errorMessage => _errorMessage;
  AudioService get audioService => _audioService;

  Future<void> initializeChat(String userId) async {
    _isLoading = true;
    _userId = userId;
    notifyListeners();

    try {
      // Initialize speech recognition
      _speechEnabled = await _speechToText.initialize(
        onError: (error) {
          debugPrint('Speech error: ${error.errorMsg}');
        },
        onStatus: (status) {
          debugPrint('Speech status: $status');
        },
      );
      debugPrint('Speech recognition enabled: $_speechEnabled');
      
      // List available locales
      if (_speechEnabled) {
        final locales = await _speechToText.locales();
        debugPrint('Available locales: ${locales.map((l) => l.localeId).join(', ')}');
      }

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

  // ==================== SPEECH-TO-TEXT ONLY (NO AUDIO RECORDING) ====================

  /// Start speech recognition ONLY - no audio file recording
  Future<bool> startRecording() async {
    if (!_speechEnabled) {
      _errorMessage = 'Speech recognition not available on this device';
      notifyListeners();
      return false;
    }

    try {
      _currentTranscription = '';
      _errorMessage = null;
      _recordingDuration = 0;
      
      // Start listening for speech
      await _speechToText.listen(
        onResult: _onSpeechResult,
        listenFor: const Duration(minutes: 2), // Listen for up to 2 minutes
        pauseFor: const Duration(seconds: 10), // Pause after 10 seconds of silence
        partialResults: true,
        localeId: 'en_US', // Change to 'ar_SA' for Arabic, 'fr_FR' for French, etc.
        listenMode: ListenMode.dictation,
      );

      _isRecording = true;
      
      // Start duration timer
      _durationTimer?.cancel();
      _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        _recordingDuration++;
        notifyListeners();
      });
      
      notifyListeners();
      debugPrint('Speech recognition started (speech-only mode)');
      return true;
    } catch (e) {
      debugPrint('Error starting speech recognition: $e');
      _errorMessage = 'Failed to start speech recognition: $e';
      notifyListeners();
      return false;
    }
  }

  /// Called when speech recognition gets results
  void _onSpeechResult(SpeechRecognitionResult result) {
    _currentTranscription = result.recognizedWords;
    debugPrint('Transcription: $_currentTranscription (final: ${result.finalResult})');
    notifyListeners();
  }

  /// Stop recording and send transcribed text to Gemini
  Future<bool> stopRecordingAndSend({
    required UserModel user,
    List<DocumentModel>? documents,
  }) async {
    if (_conversationId == null) {
      _errorMessage = 'Chat not initialized';
      notifyListeners();
      return false;
    }

    // Stop timer
    _durationTimer?.cancel();
    _durationTimer = null;

    _isRecording = false;
    _isTranscribing = true;
    notifyListeners();

    try {
      // Stop speech recognition
      await _speechToText.stop();
      
      // Wait a moment for final results
      await Future.delayed(const Duration(milliseconds: 300));
      
      final transcription = _currentTranscription.trim();
      debugPrint('Final transcription: "$transcription"');

      _isTranscribing = false;

      // Check if we have transcription
      if (transcription.isEmpty) {
        _errorMessage = 'Could not hear you. Please speak clearly and try again.';
        _recordingDuration = 0;
        notifyListeners();
        return false;
      }

      // Create user message with transcribed text
      final userMessage = MessageModel(
        id: _uuid.v4(),
        conversationId: _conversationId!,
        role: 'user',
        content: transcription,
        timestamp: DateTime.now(),
        metadata: {
          'isVoiceMessage': true,
        },
      );

      await _firestoreService.saveMessage(userMessage);

      // Clear state
      _currentTranscription = '';
      _recordingDuration = 0;

      // Send to Gemini
      _isSending = true;
      notifyListeners();

      final recentMessages = _messages.length > 10
          ? _messages.sublist(_messages.length - 10)
          : _messages;

      final result = await _geminiService.chatWithContext(
        userMessage: transcription,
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
      _isRecording = false;
      _isTranscribing = false;
      _isSending = false;
      _recordingDuration = 0;
      notifyListeners();
      return false;
    }
  }

  /// Cancel recording
  Future<void> cancelRecording() async {
    try {
      _durationTimer?.cancel();
      _durationTimer = null;
      await _speechToText.stop();
      
      _isRecording = false;
      _isTranscribing = false;
      _currentTranscription = '';
      _recordingDuration = 0;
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
    _speechToText.stop();
    _audioService.dispose();
    super.dispose();
  }
}