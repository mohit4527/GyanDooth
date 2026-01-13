import '../../../../core/enums.dart';

/// Represents a file shared in the SuperBoard session
class SharedFile {
  final String id;
  final String fileName;
  final String filePath;
  final SuperBoardFileType fileType;
  final int fileSize;
  final String uploadedBy;
  final DateTime uploadTime;
  final FileShareStatus status;
  final String? thumbnailPath;
  final Map<String, dynamic>? metadata;

  SharedFile({
    required this.id,
    required this.fileName,
    required this.filePath,
    required this.fileType,
    required this.fileSize,
    required this.uploadedBy,
    required this.uploadTime,
    required this.status,
    this.thumbnailPath,
    this.metadata,
  });

  SharedFile copyWith({
    String? id,
    String? fileName,
    String? filePath,
    SuperBoardFileType? fileType,
    int? fileSize,
    String? uploadedBy,
    DateTime? uploadTime,
    FileShareStatus? status,
    String? thumbnailPath,
    Map<String, dynamic>? metadata,
  }) => SharedFile(
    id: id ?? this.id,
    fileName: fileName ?? this.fileName,
    filePath: filePath ?? this.filePath,
    fileType: fileType ?? this.fileType,
    fileSize: fileSize ?? this.fileSize,
    uploadedBy: uploadedBy ?? this.uploadedBy,
    uploadTime: uploadTime ?? this.uploadTime,
    status: status ?? this.status,
    thumbnailPath: thumbnailPath ?? this.thumbnailPath,
    metadata: metadata ?? this.metadata,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'fileName': fileName,
    'filePath': filePath,
    'fileType': fileType.name,
    'fileSize': fileSize,
    'uploadedBy': uploadedBy,
    'uploadTime': uploadTime.millisecondsSinceEpoch,
    'status': status.name,
    'thumbnailPath': thumbnailPath,
    'metadata': metadata,
  };

  factory SharedFile.fromJson(Map<String, dynamic> json) => SharedFile(
    id: json['id'],
    fileName: json['fileName'],
    filePath: json['filePath'],
    fileType: SuperBoardFileType.values.firstWhere(
      (e) => e.name == json['fileType'],
    ),
    fileSize: json['fileSize'],
    uploadedBy: json['uploadedBy'],
    uploadTime: DateTime.fromMillisecondsSinceEpoch(json['uploadTime']),
    status: FileShareStatus.values.firstWhere((e) => e.name == json['status']),
    thumbnailPath: json['thumbnailPath'],
    metadata: json['metadata'],
  );

  /// Get file extension from fileName
  String get fileExtension {
    final parts = fileName.split('.');
    return parts.length > 1 ? parts.last.toLowerCase() : '';
  }

  /// Check if file is an image
  bool get isImage {
    const imageExtensions = ['jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp'];
    return imageExtensions.contains(fileExtension);
  }

  /// Check if file is a document
  bool get isDocument {
    const docExtensions = ['pdf', 'doc', 'docx', 'ppt', 'pptx', 'txt'];
    return docExtensions.contains(fileExtension);
  }

  /// Get human readable file size
  String get formattedFileSize {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    }
    if (fileSize < 1024 * 1024 * 1024) {
      return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(fileSize / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}
