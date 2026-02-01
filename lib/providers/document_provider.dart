import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import '../services/firebase/firestore_service.dart';
import '../services/firebase/storage_service.dart';
import '../services/gemini/gemini_service.dart';
import '../models/document_model.dart';
import '../core/utils/helpers.dart';

class DocumentProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final StorageService _storageService = StorageService();
  final GeminiService _geminiService = GeminiService();

  List<DocumentModel> _documents = [];
  DocumentModel? _selectedDocument;
  bool _isLoading = false;
  bool _isUploading = false;
  double _uploadProgress = 0;
  String? _errorMessage;
  StreamSubscription? _documentsSubscription;

  List<DocumentModel> get documents => _documents;
  List<DocumentModel> get pdfDocuments => _documents.where((d) => d.isPdf).toList();
  List<DocumentModel> get imageDocuments => _documents.where((d) => d.isImage).toList();
  List<DocumentModel> get textDocuments => _documents.where((d) => d.isText).toList();
  DocumentModel? get selectedDocument => _selectedDocument;
  bool get isLoading => _isLoading;
  bool get isUploading => _isUploading;
  double get uploadProgress => _uploadProgress;
  String? get errorMessage => _errorMessage;

  void loadDocuments(String userId) {
    _documentsSubscription?.cancel();
    _documentsSubscription = _firestoreService.getDocumentsStream(userId).listen(
      (documents) {
        _documents = documents;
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

  Future<bool> uploadDocument({
    required File file,
    required String userId,
    String? title,
    List<String>? tags,
  }) async {
    _isUploading = true;
    _uploadProgress = 0;
    _errorMessage = null;
    notifyListeners();

    try {
      // Get file info (use path.basename for cross-platform support)
      final filename = path.basename(file.path);
      final fileType = Helpers.getFileType(filename);
      final fileSize = await file.length();

      // Upload to Firebase Storage
      _uploadProgress = 0.3;
      notifyListeners();

      final uploadResult = await _storageService.uploadDocument(file, userId);

      if (!uploadResult.isSuccess) {
        _errorMessage = uploadResult.errorMessage;
        _isUploading = false;
        notifyListeners();
        return false;
      }

      _uploadProgress = 0.6;
      notifyListeners();

      // Extract text content (for PDFs and text files)
      String? textContent;
      String? summary;

      // Note: In a real app, you'd use a PDF text extraction library
      // For now, we'll skip text extraction
      // if (fileType == 'pdf') {
      //   textContent = await extractTextFromPdf(file);
      // }

      // Analyze document with Gemini if we have text content
      if (textContent != null && textContent.isNotEmpty) {
        _uploadProgress = 0.8;
        notifyListeners();

        final analysisResult = await _geminiService.analyzeDocument(textContent);
        if (analysisResult.isSuccess && analysisResult.data != null) {
          summary = analysisResult.data!.summary;
        }
      }

      _uploadProgress = 0.9;
      notifyListeners();

      // Create document metadata
      final document = DocumentModel(
        id: '',
        userId: userId,
        filename: title ?? filename,
        fileType: fileType,
        fileUrl: uploadResult.downloadUrl!,
        textContent: textContent,
        summary: summary,
        fileSize: fileSize,
        uploadedAt: DateTime.now(),
        tags: tags ?? [],
        isAnalyzed: summary != null,
      );

      // Save to Firestore
      await _firestoreService.createDocument(document);

      _uploadProgress = 1.0;
      _isUploading = false;
      notifyListeners();

      return true;
    } catch (e) {
      // Provide more detailed error information
      final errorDetails = e.toString();
      if (errorDetails.contains('unauthorized') || errorDetails.contains('permission')) {
        _errorMessage = 'Storage permission denied. Please update Firebase Storage rules in Firebase Console.';
      } else if (errorDetails.contains('quota')) {
        _errorMessage = 'Storage quota exceeded. Please check your Firebase plan.';
      } else if (errorDetails.contains('network') || errorDetails.contains('SocketException')) {
        _errorMessage = 'Network error. Please check your internet connection.';
      } else {
        _errorMessage = 'Upload failed: $errorDetails';
      }
      debugPrint('Document upload error: $e');
      _isUploading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> selectDocument(String documentId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _selectedDocument = await _firestoreService.getDocument(documentId);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> analyzeDocument(String documentId) async {
    final document = _documents.firstWhere(
      (d) => d.id == documentId,
      orElse: () => _selectedDocument!,
    );

    if (document.textContent == null || document.textContent!.isEmpty) {
      _errorMessage = 'No text content available for analysis';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final result = await _geminiService.analyzeDocument(document.textContent!);

      if (!result.isSuccess || result.data == null) {
        _errorMessage = result.errorMessage ?? 'Failed to analyze document';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Update document with analysis
      await _firestoreService.updateDocument(documentId, {
        'summary': result.data!.summary,
        'isAnalyzed': true,
        'metadata': {
          'keyConcepts': result.data!.keyConcepts,
          'mainTopics': result.data!.mainTopics,
          'documentType': result.data!.documentType,
        },
      });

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

  Future<bool> updateDocument(String documentId, Map<String, dynamic> updates) async {
    try {
      await _firestoreService.updateDocument(documentId, updates);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteDocument(String documentId) async {
    try {
      final document = _documents.firstWhere((d) => d.id == documentId);

      // Delete from Storage
      await _storageService.deleteFileByUrl(document.fileUrl);

      // Delete from Firestore
      await _firestoreService.deleteDocument(documentId);

      _documents.removeWhere((d) => d.id == documentId);
      if (_selectedDocument?.id == documentId) {
        _selectedDocument = null;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  List<DocumentModel> searchDocuments(String query) {
    final lowerQuery = query.toLowerCase();
    return _documents.where((doc) {
      return doc.filename.toLowerCase().contains(lowerQuery) ||
          (doc.summary?.toLowerCase().contains(lowerQuery) ?? false) ||
          doc.tags.any((tag) => tag.toLowerCase().contains(lowerQuery));
    }).toList();
  }

  List<DocumentModel> filterByType(String type) {
    switch (type.toLowerCase()) {
      case 'pdf':
        return pdfDocuments;
      case 'image':
        return imageDocuments;
      case 'text':
        return textDocuments;
      default:
        return _documents;
    }
  }

  void clearSelection() {
    _selectedDocument = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _documentsSubscription?.cancel();
    super.dispose();
  }
}
