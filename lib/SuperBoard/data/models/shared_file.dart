/// Represents a file shared in the whiteboard session
class SharedFile {
  final String fileId;
  final String fileName;
  final String filePath; // Local path or Firebase URL
  final String fileType; // image, pdf, document, etc.
  final int fileSize;
  final String uploadedBy;
  final DateTime uploadTime;
  final String? thumbnailUrl;
  final bool isUploaded; // true if uploaded to Firebase
  final String? downloadUrl; // Firebase download URL

  const SharedFile({
    required this.fileId,
    required this.fileName,
    required this.filePath,
    required this.fileType,
    required this.fileSize,
    required this.uploadedBy,
    required this.uploadTime,
    this.thumbnailUrl,
    this.isUploaded = false,
    this.downloadUrl,
  });

  /// Create copy with updated fields
  SharedFile copyWith({
    String? fileId,
    String? fileName,
    String? filePath,
    String? fileType,
    int? fileSize,
    String? uploadedBy,
    DateTime? uploadTime,
    String? thumbnailUrl,
    bool? isUploaded,
    String? downloadUrl,
  }) {
    return SharedFile(
      fileId: fileId ?? this.fileId,
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
      fileType: fileType ?? this.fileType,
      fileSize: fileSize ?? this.fileSize,
      uploadedBy: uploadedBy ?? this.uploadedBy,
      uploadTime: uploadTime ?? this.uploadTime,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      isUploaded: isUploaded ?? this.isUploaded,
      downloadUrl: downloadUrl ?? this.downloadUrl,
    );
  }

  /// Check if file is an image
  bool get isImage => [
    'jpg',
    'jpeg',
    'png',
    'gif',
    'bmp',
    'webp',
  ].contains(fileExtension.toLowerCase());

  /// Check if file is a PDF
  bool get isPdf => fileExtension.toLowerCase() == 'pdf';

  /// Check if file is a document
  bool get isDocument =>
      ['doc', 'docx', 'txt', 'rtf'].contains(fileExtension.toLowerCase());

  /// Get file extension
  String get fileExtension {
    final parts = fileName.split('.');
    return parts.isNotEmpty ? parts.last : '';
  }

  /// Get formatted file size
  String get formattedSize {
    if (fileSize < 1024) return '${fileSize}B';
    if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)}KB';
    }
    if (fileSize < 1024 * 1024 * 1024) {
      return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)}MB';
    }
    return '${(fileSize / (1024 * 1024 * 1024)).toStringAsFixed(1)}GB';
  }

  /// Generate unique file ID
  static String generateFileId(String uploaderId) {
    return '${uploaderId}_file_${DateTime.now().millisecondsSinceEpoch}';
  }

  /// Convert to JSON for transmission
  Map<String, dynamic> toJson() => {
    'fileId': fileId,
    'fileName': fileName,
    'filePath': filePath,
    'fileType': fileType,
    'fileSize': fileSize,
    'uploadedBy': uploadedBy,
    'uploadTime': uploadTime.millisecondsSinceEpoch,
    'thumbnailUrl': thumbnailUrl,
    'isUploaded': isUploaded,
    'downloadUrl': downloadUrl,
  };

  /// Create from JSON
  factory SharedFile.fromJson(Map<String, dynamic> json) => SharedFile(
    fileId: json['fileId'] ?? '',
    fileName: json['fileName'] ?? '',
    filePath: json['filePath'] ?? '',
    fileType: json['fileType'] ?? '',
    fileSize: json['fileSize'] ?? 0,
    uploadedBy: json['uploadedBy'] ?? '',
    uploadTime: DateTime.fromMillisecondsSinceEpoch(json['uploadTime'] ?? 0),
    thumbnailUrl: json['thumbnailUrl'],
    isUploaded: json['isUploaded'] ?? false,
    downloadUrl: json['downloadUrl'],
  );

  @override
  String toString() =>
      'SharedFile(id: $fileId, name: $fileName, size: $formattedSize)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SharedFile &&
          runtimeType == other.runtimeType &&
          fileId == other.fileId;

  @override
  int get hashCode => fileId.hashCode;
}
