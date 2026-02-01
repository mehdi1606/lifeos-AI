import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path/path.dart' as path;
import 'package:uuid/uuid.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final Uuid _uuid = const Uuid();

  // Upload document file
  Future<StorageResult> uploadDocument(File file, String userId) async {
    try {
      debugPrint('Starting upload for user: $userId');
      debugPrint('File path: ${file.path}');

      // Check if file exists
      if (!await file.exists()) {
        return StorageResult.failure('File does not exist at path: ${file.path}');
      }

      final extension = path.extension(file.path);
      final filename = '${_uuid.v4()}$extension';
      final storagePath = 'users/$userId/documents/$filename';

      debugPrint('Storage path: $storagePath');
      debugPrint('Content type: ${_getContentType(extension)}');

      // Read file as bytes for better compatibility
      final Uint8List fileBytes = await file.readAsBytes();
      debugPrint('File size: ${fileBytes.length} bytes');

      final ref = _storage.ref().child(storagePath);

      // Upload using putData instead of putFile for better compatibility
      final uploadTask = ref.putData(
        fileBytes,
        SettableMetadata(
          contentType: _getContentType(extension),
          customMetadata: {
            'userId': userId,
            'originalFilename': path.basename(file.path),
            'uploadedAt': DateTime.now().toIso8601String(),
          },
        ),
      );

      // Track upload progress
      uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
        final progress = snapshot.bytesTransferred / snapshot.totalBytes;
        debugPrint('Upload progress: ${(progress * 100).toStringAsFixed(2)}%');
      });

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      debugPrint('Upload successful! URL: $downloadUrl');

      return StorageResult.success(
        downloadUrl: downloadUrl,
        storagePath: storagePath,
        filename: filename,
      );
    } on FirebaseException catch (e) {
      debugPrint('Firebase error: ${e.code} - ${e.message}');
      return StorageResult.failure('Firebase error: ${e.code} - ${e.message}');
    } catch (e, stackTrace) {
      debugPrint('Upload error: $e');
      debugPrint('Stack trace: $stackTrace');
      return StorageResult.failure('Failed to upload file: ${e.toString()}');
    }
  }

  // Upload profile image
  Future<StorageResult> uploadProfileImage(File file, String userId) async {
    try {
      final extension = path.extension(file.path);
      final filename = 'profile$extension';
      final storagePath = 'users/$userId/profile/$filename';

      final ref = _storage.ref().child(storagePath);
      final uploadTask = ref.putFile(
        file,
        SettableMetadata(
          contentType: _getContentType(extension),
        ),
      );

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      return StorageResult.success(
        downloadUrl: downloadUrl,
        storagePath: storagePath,
        filename: filename,
      );
    } on FirebaseException catch (e) {
      return StorageResult.failure(_getErrorMessage(e.code));
    } catch (e) {
      return StorageResult.failure('Failed to upload image: ${e.toString()}');
    }
  }

  // Upload file from bytes
  Future<StorageResult> uploadBytes(
    List<int> bytes,
    String userId,
    String filename,
    String folder,
  ) async {
    try {
      final extension = path.extension(filename);
      final uniqueFilename = '${_uuid.v4()}$extension';
      final storagePath = 'users/$userId/$folder/$uniqueFilename';

      final ref = _storage.ref().child(storagePath);
      final uploadTask = ref.putData(
        bytes as dynamic,
        SettableMetadata(
          contentType: _getContentType(extension),
          customMetadata: {
            'userId': userId,
            'originalFilename': filename,
            'uploadedAt': DateTime.now().toIso8601String(),
          },
        ),
      );

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      return StorageResult.success(
        downloadUrl: downloadUrl,
        storagePath: storagePath,
        filename: uniqueFilename,
      );
    } on FirebaseException catch (e) {
      return StorageResult.failure(_getErrorMessage(e.code));
    } catch (e) {
      return StorageResult.failure('Failed to upload file: ${e.toString()}');
    }
  }

  // Upload audio file
  Future<StorageResult> uploadAudio({
    required File file,
    required String userId,
  }) async {
    try {
      debugPrint('Starting audio upload for user: $userId');
      debugPrint('Audio file path: ${file.path}');

      if (!await file.exists()) {
        return StorageResult.failure('Audio file does not exist');
      }

      final extension = path.extension(file.path);
      final filename = '${_uuid.v4()}$extension';
      final storagePath = 'users/$userId/audio/$filename';

      debugPrint('Audio storage path: $storagePath');

      final Uint8List fileBytes = await file.readAsBytes();
      debugPrint('Audio file size: ${fileBytes.length} bytes');

      final ref = _storage.ref().child(storagePath);

      final uploadTask = ref.putData(
        fileBytes,
        SettableMetadata(
          contentType: _getContentType(extension),
          customMetadata: {
            'userId': userId,
            'originalFilename': path.basename(file.path),
            'uploadedAt': DateTime.now().toIso8601String(),
            'type': 'audio',
          },
        ),
      );

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      debugPrint('Audio upload successful! URL: $downloadUrl');

      return StorageResult.success(
        downloadUrl: downloadUrl,
        storagePath: storagePath,
        filename: filename,
      );
    } on FirebaseException catch (e) {
      debugPrint('Firebase audio upload error: ${e.code} - ${e.message}');
      return StorageResult.failure('Firebase error: ${e.code} - ${e.message}');
    } catch (e, stackTrace) {
      debugPrint('Audio upload error: $e');
      debugPrint('Stack trace: $stackTrace');
      return StorageResult.failure('Failed to upload audio: ${e.toString()}');
    }
  }

  // Delete file
  Future<StorageResult> deleteFile(String storagePath) async {
    try {
      await _storage.ref().child(storagePath).delete();
      return StorageResult.success();
    } on FirebaseException catch (e) {
      return StorageResult.failure(_getErrorMessage(e.code));
    } catch (e) {
      return StorageResult.failure('Failed to delete file: ${e.toString()}');
    }
  }

  // Delete file by URL
  Future<StorageResult> deleteFileByUrl(String fileUrl) async {
    try {
      final ref = _storage.refFromURL(fileUrl);
      await ref.delete();
      return StorageResult.success();
    } on FirebaseException catch (e) {
      return StorageResult.failure(_getErrorMessage(e.code));
    } catch (e) {
      return StorageResult.failure('Failed to delete file: ${e.toString()}');
    }
  }

  // Get download URL
  Future<String?> getDownloadUrl(String storagePath) async {
    try {
      return await _storage.ref().child(storagePath).getDownloadURL();
    } catch (e) {
      return null;
    }
  }

  // Get file metadata
  Future<FullMetadata?> getFileMetadata(String storagePath) async {
    try {
      return await _storage.ref().child(storagePath).getMetadata();
    } catch (e) {
      return null;
    }
  }

  // Get content type based on extension
  String _getContentType(String extension) {
    switch (extension.toLowerCase()) {
      case '.pdf':
        return 'application/pdf';
      case '.jpg':
      case '.jpeg':
        return 'image/jpeg';
      case '.png':
        return 'image/png';
      case '.gif':
        return 'image/gif';
      case '.webp':
        return 'image/webp';
      case '.txt':
        return 'text/plain';
      case '.doc':
        return 'application/msword';
      case '.docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case '.m4a':
        return 'audio/mp4';
      case '.mp3':
        return 'audio/mpeg';
      case '.wav':
        return 'audio/wav';
      case '.aac':
        return 'audio/aac';
      case '.ogg':
        return 'audio/ogg';
      default:
        return 'application/octet-stream';
    }
  }

  // Get user-friendly error message
  String _getErrorMessage(String code) {
    switch (code) {
      case 'storage/unauthorized':
        return 'You do not have permission to perform this action.';
      case 'storage/canceled':
        return 'Upload was canceled.';
      case 'storage/unknown':
        return 'An unknown error occurred.';
      case 'storage/object-not-found':
        return 'File not found.';
      case 'storage/bucket-not-found':
        return 'Storage bucket not found.';
      case 'storage/quota-exceeded':
        return 'Storage quota exceeded.';
      case 'storage/retry-limit-exceeded':
        return 'Operation timed out. Please try again.';
      default:
        return 'An error occurred. Please try again.';
    }
  }
}

class StorageResult {
  final bool isSuccess;
  final String? downloadUrl;
  final String? storagePath;
  final String? filename;
  final String? errorMessage;

  StorageResult._({
    required this.isSuccess,
    this.downloadUrl,
    this.storagePath,
    this.filename,
    this.errorMessage,
  });

  factory StorageResult.success({
    String? downloadUrl,
    String? storagePath,
    String? filename,
  }) {
    return StorageResult._(
      isSuccess: true,
      downloadUrl: downloadUrl,
      storagePath: storagePath,
      filename: filename,
    );
  }

  factory StorageResult.failure(String message) {
    return StorageResult._(isSuccess: false, errorMessage: message);
  }
}
