import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_recognition_error.dart';

class SpeechService {
  static final SpeechService _instance = SpeechService._internal();
  factory SpeechService() => _instance;
  SpeechService._internal();

  final SpeechToText _speechToText = SpeechToText();
  
  bool _isInitialized = false;
  bool _isListening = false;
  String _transcribedText = '';
  String _currentLocaleId = 'en_US';
  
  // Stream controllers
  final _transcriptionController = StreamController<String>.broadcast();
  final _listeningStateController = StreamController<bool>.broadcast();
  final _errorController = StreamController<String>.broadcast();
  
  // Getters
  Stream<String> get transcriptionStream => _transcriptionController.stream;
  Stream<bool> get listeningStateStream => _listeningStateController.stream;
  Stream<String> get errorStream => _errorController.stream;
  
  bool get isInitialized => _isInitialized;
  bool get isListening => _isListening;
  String get transcribedText => _transcribedText;
  
  /// Initialize the speech recognition service
  Future<bool> initialize() async {
    if (_isInitialized) return true;
    
    try {
      _isInitialized = await _speechToText.initialize(
        onError: _onError,
        onStatus: _onStatus,
        debugLogging: kDebugMode,
      );
      
      if (_isInitialized) {
        // Get available locales and set default
        final locales = await _speechToText.locales();
        debugPrint('Available locales: ${locales.map((l) => l.localeId).join(', ')}');
        
        // Try to find Arabic or keep English as default
        final arabicLocale = locales.firstWhere(
          (l) => l.localeId.startsWith('ar'),
          orElse: () => locales.firstWhere(
            (l) => l.localeId.startsWith('en'),
            orElse: () => locales.first,
          ),
        );
        _currentLocaleId = arabicLocale.localeId;
        debugPrint('Selected locale: $_currentLocaleId');
      }
      
      debugPrint('Speech recognition initialized: $_isInitialized');
      return _isInitialized;
    } catch (e) {
      debugPrint('Error initializing speech recognition: $e');
      _errorController.add('Failed to initialize speech recognition: $e');
      return false;
    }
  }
  
  /// Set the locale for speech recognition
  Future<void> setLocale(String localeId) async {
    _currentLocaleId = localeId;
    debugPrint('Locale set to: $_currentLocaleId');
  }
  
  /// Get available locales
  Future<List<LocaleName>> getAvailableLocales() async {
    if (!_isInitialized) {
      await initialize();
    }
    return await _speechToText.locales();
  }
  
  /// Start listening for speech
  Future<bool> startListening({
    String? localeId,
    Duration? listenFor,
    Duration? pauseFor,
  }) async {
    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) {
        _errorController.add('Speech recognition not available');
        return false;
      }
    }
    
    if (_isListening) {
      debugPrint('Already listening');
      return true;
    }
    
    _transcribedText = '';
    _transcriptionController.add('');
    
    try {
      await _speechToText.listen(
        onResult: _onResult,
        localeId: localeId ?? _currentLocaleId,
        listenFor: listenFor ?? const Duration(seconds: 30),
        pauseFor: pauseFor ?? const Duration(seconds: 3),
        partialResults: true,
        cancelOnError: false,
        listenMode: ListenMode.dictation,
      );
      
      _isListening = true;
      _listeningStateController.add(true);
      debugPrint('Started listening with locale: ${localeId ?? _currentLocaleId}');
      return true;
    } catch (e) {
      debugPrint('Error starting speech recognition: $e');
      _errorController.add('Failed to start listening: $e');
      return false;
    }
  }
  
  /// Stop listening and return the final transcription
  Future<String> stopListening() async {
    if (!_isListening) {
      return _transcribedText;
    }
    
    try {
      await _speechToText.stop();
      _isListening = false;
      _listeningStateController.add(false);
      debugPrint('Stopped listening. Final text: $_transcribedText');
      return _transcribedText;
    } catch (e) {
      debugPrint('Error stopping speech recognition: $e');
      _isListening = false;
      _listeningStateController.add(false);
      return _transcribedText;
    }
  }
  
  /// Cancel listening without returning result
  Future<void> cancelListening() async {
    if (!_isListening) return;
    
    try {
      await _speechToText.cancel();
      _isListening = false;
      _transcribedText = '';
      _listeningStateController.add(false);
      _transcriptionController.add('');
      debugPrint('Cancelled listening');
    } catch (e) {
      debugPrint('Error cancelling speech recognition: $e');
    }
  }
  
  /// Callback for speech recognition results
  void _onResult(SpeechRecognitionResult result) {
    _transcribedText = result.recognizedWords;
    _transcriptionController.add(_transcribedText);
    
    debugPrint('Transcription (final: ${result.finalResult}): $_transcribedText');
    
    if (result.finalResult) {
      _isListening = false;
      _listeningStateController.add(false);
    }
  }
  
  /// Callback for speech recognition errors
  void _onError(SpeechRecognitionError error) {
    debugPrint('Speech recognition error: ${error.errorMsg}');
    _errorController.add(error.errorMsg);
    
    if (error.permanent) {
      _isListening = false;
      _listeningStateController.add(false);
    }
  }
  
  /// Callback for status changes
  void _onStatus(String status) {
    debugPrint('Speech recognition status: $status');
    
    if (status == 'done' || status == 'notListening') {
      _isListening = false;
      _listeningStateController.add(false);
    }
  }
  
  /// Check if speech recognition is available on this device
  Future<bool> isAvailable() async {
    if (!_isInitialized) {
      return await initialize();
    }
    return _isInitialized;
  }
  
  /// Dispose resources
  void dispose() {
    _speechToText.stop();
    _transcriptionController.close();
    _listeningStateController.close();
    _errorController.close();
  }
}