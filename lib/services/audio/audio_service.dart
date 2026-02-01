import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:permission_handler/permission_handler.dart';

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();

  bool _isRecording = false;
  bool _isPlaying = false;
  String? _currentPlayingUrl;
  DateTime? _recordingStartTime;

  // Stream controllers
  final _recordingStateController = StreamController<bool>.broadcast();
  final _playingStateController = StreamController<bool>.broadcast();
  final _recordingDurationController = StreamController<int>.broadcast();
  final _playbackPositionController = StreamController<Duration>.broadcast();

  Stream<bool> get recordingStateStream => _recordingStateController.stream;
  Stream<bool> get playingStateStream => _playingStateController.stream;
  Stream<int> get recordingDurationStream => _recordingDurationController.stream;
  Stream<Duration> get playbackPositionStream => _playbackPositionController.stream;

  bool get isRecording => _isRecording;
  bool get isPlaying => _isPlaying;
  String? get currentPlayingUrl => _currentPlayingUrl;

  Timer? _durationTimer;

  Future<bool> requestPermission() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  Future<bool> hasPermission() async {
    return await Permission.microphone.isGranted;
  }

  Future<String?> startRecording() async {
    try {
      // Check permission
      final hasPermission = await this.hasPermission();
      if (!hasPermission) {
        final granted = await requestPermission();
        if (!granted) {
          debugPrint('Microphone permission denied');
          return null;
        }
      }

      // Check if recorder is available
      final isAvailable = await _recorder.hasPermission();
      if (!isAvailable) {
        debugPrint('Audio recorder not available');
        return null;
      }

      // Get temp directory
      final directory = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filePath = '${directory.path}/audio_$timestamp.m4a';

      // Configure and start recording
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
        ),
        path: filePath,
      );

      _isRecording = true;
      _recordingStartTime = DateTime.now();
      _recordingStateController.add(true);

      // Start duration timer
      _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (_recordingStartTime != null) {
          final duration = DateTime.now().difference(_recordingStartTime!).inSeconds;
          _recordingDurationController.add(duration);
        }
      });

      debugPrint('Recording started: $filePath');
      return filePath;
    } catch (e) {
      debugPrint('Error starting recording: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> stopRecording() async {
    try {
      _durationTimer?.cancel();
      _durationTimer = null;

      final path = await _recorder.stop();

      _isRecording = false;
      _recordingStateController.add(false);
      _recordingDurationController.add(0);

      if (path == null) {
        debugPrint('Recording path is null');
        return null;
      }

      // Calculate duration
      final duration = _recordingStartTime != null
          ? DateTime.now().difference(_recordingStartTime!).inSeconds
          : 0;
      _recordingStartTime = null;

      // Check if file exists and has content
      final file = File(path);
      if (!await file.exists()) {
        debugPrint('Recording file does not exist');
        return null;
      }

      final fileSize = await file.length();
      if (fileSize < 1000) {
        // File too small, probably empty
        debugPrint('Recording file too small: $fileSize bytes');
        await file.delete();
        return null;
      }

      debugPrint('Recording stopped: $path (${duration}s, $fileSize bytes)');
      return {
        'path': path,
        'duration': duration,
      };
    } catch (e) {
      debugPrint('Error stopping recording: $e');
      _isRecording = false;
      _recordingStateController.add(false);
      return null;
    }
  }

  Future<void> cancelRecording() async {
    try {
      _durationTimer?.cancel();
      _durationTimer = null;

      final path = await _recorder.stop();

      _isRecording = false;
      _recordingStartTime = null;
      _recordingStateController.add(false);
      _recordingDurationController.add(0);

      // Delete the file
      if (path != null) {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      }

      debugPrint('Recording cancelled');
    } catch (e) {
      debugPrint('Error cancelling recording: $e');
    }
  }

  Future<void> playAudio(String url) async {
    try {
      // Stop current playback if any
      if (_isPlaying) {
        await stopAudio();
      }

      _currentPlayingUrl = url;
      _isPlaying = true;
      _playingStateController.add(true);

      // Listen to player events
      _player.onPlayerComplete.listen((_) {
        _isPlaying = false;
        _currentPlayingUrl = null;
        _playingStateController.add(false);
      });

      _player.onPositionChanged.listen((position) {
        _playbackPositionController.add(position);
      });

      // Play audio
      if (url.startsWith('http')) {
        await _player.play(UrlSource(url));
      } else {
        await _player.play(DeviceFileSource(url));
      }

      debugPrint('Playing audio: $url');
    } catch (e) {
      debugPrint('Error playing audio: $e');
      _isPlaying = false;
      _currentPlayingUrl = null;
      _playingStateController.add(false);
    }
  }

  Future<void> pauseAudio() async {
    try {
      await _player.pause();
      _isPlaying = false;
      _playingStateController.add(false);
    } catch (e) {
      debugPrint('Error pausing audio: $e');
    }
  }

  Future<void> resumeAudio() async {
    try {
      await _player.resume();
      _isPlaying = true;
      _playingStateController.add(true);
    } catch (e) {
      debugPrint('Error resuming audio: $e');
    }
  }

  Future<void> stopAudio() async {
    try {
      await _player.stop();
      _isPlaying = false;
      _currentPlayingUrl = null;
      _playingStateController.add(false);
    } catch (e) {
      debugPrint('Error stopping audio: $e');
    }
  }

  Future<void> seekTo(Duration position) async {
    try {
      await _player.seek(position);
    } catch (e) {
      debugPrint('Error seeking audio: $e');
    }
  }

  String formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  void dispose() {
    _durationTimer?.cancel();
    _recorder.dispose();
    _player.dispose();
    _recordingStateController.close();
    _playingStateController.close();
    _recordingDurationController.close();
    _playbackPositionController.close();
  }
}
