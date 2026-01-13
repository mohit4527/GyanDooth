import 'dart:io';
import 'dart:typed_data';
import 'dart:developer' as developer;
import 'package:path/path.dart' as path;
import '../data/models/shared_file.dart';

/// Upload progress callback
typedef UploadProgressCallback = void Function(double progress);

/// Upload result
class UploadResult {
  final bool success;
  final String? downloadUrl;
  final String? error;
  final SharedFile? sharedFile;

  UploadResult({
    required this.success,
    this.downloadUrl,
    this.error,
    this.sharedFile,
  });
}

// Mock Firebase Storage types
class MockFirebaseStorage {
  MockReference ref() => MockReference();
  MockReference refFromURL(String url) => MockReference();
}

class MockReference {
  MockReference child(String path) => MockReference();
  MockUploadTask putFile(File file, [MockSettableMetadata? metadata]) =>
      MockUploadTask();
  MockUploadTask putData(Uint8List data, [MockSettableMetadata? metadata]) =>
      MockUploadTask();
  Future<String> getDownloadURL() async => 'https://mock-url.com/file.pdf';
  Future<void> delete() async {}
  Future<MockFullMetadata> getMetadata() async => MockFullMetadata();
  Future<MockListResult> listAll() async => MockListResult();
}

class MockUploadTask {
  Stream<MockTaskSnapshot> get snapshotEvents =>
      Stream.value(MockTaskSnapshot());
  Future<MockTaskSnapshot> get future => Future.value(MockTaskSnapshot());
}

class MockTaskSnapshot {
  int get bytesTransferred => 100;
  int get totalBytes => 100;
  String get state => 'success';
}

class MockSettableMetadata {
  final String? contentType;
  final Map<String, String>? customMetadata;
  MockSettableMetadata({this.contentType, this.customMetadata});
}

class MockFullMetadata {
  final String? contentType;
  final Map<String, String>? customMetadata;
  MockFullMetadata({this.contentType, this.customMetadata});
}

class MockListResult {
  final List<MockReference> items = [];
}

enum MockTaskState { success, error, running }

/// Firebase Storage service for file uploads (Mock implementation)
class FileUploadService {
  static FileUploadService? _instance;
  static FileUploadService get instance => _instance ??= FileUploadService._();
  FileUploadService._();

  MockFirebaseStorage _storage = MockFirebaseStorage();
  final String _basePath = 'whiteboard_files';

  /// Initialize Firebase Storage (Mock)
  void initialize() {
    _storage = MockFirebaseStorage();
    developer.log('Mock Firebase Storage initialized');
  }

  /// Upload file to Firebase Storage
  Future<UploadResult> uploadFile({
    required File file,
    required String userId,
    required String sessionId,
    UploadProgressCallback? onProgress,
  }) async {
    try {
      final fileName = path.basename(file.path);
      final fileExtension = path.extension(fileName).toLowerCase();
      final timestamp = DateTime.now().millisecondsSinceEpoch;

      // Create unique file path
      final filePath = '$_basePath/$sessionId/$userId/${timestamp}_$fileName';

      // Create reference
      final ref = _storage.ref().child(filePath);

      // Get file size
      final fileSize = await file.length();

      // Create metadata
      final metadata = MockSettableMetadata(
        contentType: _getContentType(fileExtension),
        customMetadata: {
          'uploadedBy': userId,
          'sessionId': sessionId,
          'originalName': fileName,
          'uploadTime': timestamp.toString(),
        },
      );

      // Start upload
      final uploadTask = ref.putFile(file, metadata);

      // Monitor progress
      if (onProgress != null) {
        uploadTask.snapshotEvents.listen((MockTaskSnapshot snapshot) {
          final progress = snapshot.bytesTransferred / snapshot.totalBytes;
          onProgress(progress);
        });
      }

      // Wait for completion
      final snapshot = await uploadTask.future;

      if (snapshot.state == 'success') {
        // Get download URL
        final downloadUrl = await ref.getDownloadURL();

        // Create SharedFile object
        final sharedFile = SharedFile(
          fileId: SharedFile.generateFileId(userId),
          fileName: fileName,
          filePath: downloadUrl,
          fileType: _getFileType(fileExtension),
          fileSize: fileSize,
          uploadedBy: userId,
          uploadTime: DateTime.fromMillisecondsSinceEpoch(timestamp),
          isUploaded: true,
          downloadUrl: downloadUrl,
        );

        developer.log('File uploaded successfully: $downloadUrl');

        return UploadResult(
          success: true,
          downloadUrl: downloadUrl,
          sharedFile: sharedFile,
        );
      } else {
        return UploadResult(
          success: false,
          error: 'Upload failed with state: ${snapshot.state}',
        );
      }
    } catch (e) {
      developer.log('File upload error: $e');
      return UploadResult(success: false, error: e.toString());
    }
  }

  /// Upload image from bytes (for screenshots, drawings, etc.)
  Future<UploadResult> uploadImageBytes({
    required Uint8List imageBytes,
    required String userId,
    required String sessionId,
    required String fileName,
    UploadProgressCallback? onProgress,
  }) async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filePath =
          '$_basePath/$sessionId/$userId/images/${timestamp}_$fileName';

      // Create reference
      final ref = _storage.ref().child(filePath);

      // Create metadata
      final metadata = MockSettableMetadata(
        contentType: 'image/png',
        customMetadata: {
          'uploadedBy': userId,
          'sessionId': sessionId,
          'originalName': fileName,
          'uploadTime': timestamp.toString(),
          'type': 'image',
        },
      );

      // Start upload
      final uploadTask = ref.putData(imageBytes, metadata);

      // Monitor progress
      if (onProgress != null) {
        uploadTask.snapshotEvents.listen((MockTaskSnapshot snapshot) {
          final progress = snapshot.bytesTransferred / snapshot.totalBytes;
          onProgress(progress);
        });
      }

      // Wait for completion
      final snapshot = await uploadTask.future;

      if (snapshot.state == 'success') {
        final downloadUrl = await ref.getDownloadURL();

        final sharedFile = SharedFile(
          fileId: SharedFile.generateFileId(userId),
          fileName: fileName,
          filePath: downloadUrl,
          fileType: 'image',
          fileSize: imageBytes.length,
          uploadedBy: userId,
          uploadTime: DateTime.fromMillisecondsSinceEpoch(timestamp),
          isUploaded: true,
          downloadUrl: downloadUrl,
        );

        return UploadResult(
          success: true,
          downloadUrl: downloadUrl,
          sharedFile: sharedFile,
        );
      } else {
        return UploadResult(
          success: false,
          error: 'Upload failed with state: ${snapshot.state}',
        );
      }
    } catch (e) {
      developer.log('Image upload error: $e');
      return UploadResult(success: false, error: e.toString());
    }
  }

  /// Delete file from Firebase Storage
  Future<bool> deleteFile(String downloadUrl) async {
    try {
      final ref = _storage.refFromURL(downloadUrl);
      await ref.delete();
      developer.log('File deleted successfully: $downloadUrl');
      return true;
    } catch (e) {
      developer.log('File deletion error: $e');
      return false;
    }
  }

  /// Get file metadata (Mock implementation)
  Future<MockFullMetadata?> getFileMetadata(String downloadUrl) async {
    try {
      final ref = _storage.refFromURL(downloadUrl);
      return await ref.getMetadata();
    } catch (e) {
      developer.log('Failed to get file metadata: $e');
      return null;
    }
  }

  /// List files in session (Mock implementation)
  Future<List<MockReference>> listSessionFiles(String sessionId) async {
    try {
      final ref = _storage.ref().child('$_basePath/$sessionId');
      final result = await ref.listAll();
      return result.items;
    } catch (e) {
      developer.log('Failed to list session files: $e');
      return [];
    }
  }

  /// Generate thumbnail URL for images
  String? generateThumbnailUrl(String downloadUrl, {int width = 200}) {
    try {
      // Firebase Storage doesn't automatically generate thumbnails
      // You might want to use Firebase Extensions or Cloud Functions for this
      // For now, return the original URL
      return downloadUrl;
    } catch (e) {
      developer.log('Failed to generate thumbnail: $e');
      return null;
    }
  }

  /// Get content type from file extension
  String _getContentType(String extension) {
    switch (extension) {
      case '.jpg':
      case '.jpeg':
        return 'image/jpeg';
      case '.png':
        return 'image/png';
      case '.gif':
        return 'image/gif';
      case '.pdf':
        return 'application/pdf';
      case '.doc':
        return 'application/msword';
      case '.docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case '.txt':
        return 'text/plain';
      case '.mp4':
        return 'video/mp4';
      case '.mp3':
        return 'audio/mpeg';
      default:
        return 'application/octet-stream';
    }
  }

  /// Get file type category from extension
  String _getFileType(String extension) {
    switch (extension) {
      case '.jpg':
      case '.jpeg':
      case '.png':
      case '.gif':
      case '.bmp':
      case '.webp':
        return 'image';
      case '.pdf':
        return 'pdf';
      case '.doc':
      case '.docx':
      case '.txt':
      case '.rtf':
        return 'document';
      case '.mp4':
      case '.avi':
      case '.mov':
        return 'video';
      case '.mp3':
      case '.wav':
      case '.aac':
        return 'audio';
      default:
        return 'file';
    }
  }

  /// Get human readable file size
  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)}GB';
  }
}
