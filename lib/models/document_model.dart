import 'package:cloud_firestore/cloud_firestore.dart';

class DocumentModel {
  final String id;
  final String userId;
  final String filename;
  final String fileType; // pdf, image, text
  final String fileUrl;
  final String? textContent;
  final String? summary;
  final int? fileSize;
  final DateTime uploadedAt;
  final List<String> tags;
  final bool isAnalyzed;
  final Map<String, dynamic>? metadata;

  DocumentModel({
    required this.id,
    required this.userId,
    required this.filename,
    required this.fileType,
    required this.fileUrl,
    this.textContent,
    this.summary,
    this.fileSize,
    required this.uploadedAt,
    this.tags = const [],
    this.isAnalyzed = false,
    this.metadata,
  });

  factory DocumentModel.fromJson(Map<String, dynamic> json, String id) {
    return DocumentModel(
      id: id,
      userId: json['userId'] ?? '',
      filename: json['filename'] ?? '',
      fileType: json['fileType'] ?? 'text',
      fileUrl: json['fileUrl'] ?? '',
      textContent: json['textContent'],
      summary: json['summary'],
      fileSize: json['fileSize'],
      uploadedAt: (json['uploadedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      tags: List<String>.from(json['tags'] ?? []),
      isAnalyzed: json['isAnalyzed'] ?? false,
      metadata: json['metadata'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'filename': filename,
      'fileType': fileType,
      'fileUrl': fileUrl,
      'textContent': textContent,
      'summary': summary,
      'fileSize': fileSize,
      'uploadedAt': Timestamp.fromDate(uploadedAt),
      'tags': tags,
      'isAnalyzed': isAnalyzed,
      'metadata': metadata,
    };
  }

  DocumentModel copyWith({
    String? id,
    String? userId,
    String? filename,
    String? fileType,
    String? fileUrl,
    String? textContent,
    String? summary,
    int? fileSize,
    DateTime? uploadedAt,
    List<String>? tags,
    bool? isAnalyzed,
    Map<String, dynamic>? metadata,
  }) {
    return DocumentModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      filename: filename ?? this.filename,
      fileType: fileType ?? this.fileType,
      fileUrl: fileUrl ?? this.fileUrl,
      textContent: textContent ?? this.textContent,
      summary: summary ?? this.summary,
      fileSize: fileSize ?? this.fileSize,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      tags: tags ?? this.tags,
      isAnalyzed: isAnalyzed ?? this.isAnalyzed,
      metadata: metadata ?? this.metadata,
    );
  }

  bool get isPdf => fileType == 'pdf';
  bool get isImage => fileType == 'image';
  bool get isText => fileType == 'text';

  String get fileSizeText {
    if (fileSize == null) return '';
    if (fileSize! < 1024) return '$fileSize B';
    if (fileSize! < 1024 * 1024) return '${(fileSize! / 1024).toStringAsFixed(1)} KB';
    return '${(fileSize! / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String get fileTypeIcon {
    switch (fileType) {
      case 'pdf':
        return '📄';
      case 'image':
        return '🖼️';
      case 'text':
        return '📝';
      default:
        return '📎';
    }
  }

  @override
  String toString() {
    return 'DocumentModel(id: $id, filename: $filename, fileType: $fileType)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DocumentModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
