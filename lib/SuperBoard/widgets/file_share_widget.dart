import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import '../data/models/shared_file.dart';
import '../services/file_upload_service.dart';
import '../services/rtm_service.dart';

/// Widget for sharing and displaying files in whiteboard
class FileShareWidget extends StatefulWidget {
  final String userId;
  final String sessionId;
  final List<SharedFile> sharedFiles;
  final Function(SharedFile) onFileShared;
  final Function(SharedFile) onFileRemoved;

  const FileShareWidget({
    super.key,
    required this.userId,
    required this.sessionId,
    required this.sharedFiles,
    required this.onFileShared,
    required this.onFileRemoved,
  });

  @override
  State<FileShareWidget> createState() => _FileShareWidgetState();
}

class _FileShareWidgetState extends State<FileShareWidget> {
  bool _isUploading = false;
  double _uploadProgress = 0.0;
  String? _uploadingFileName;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 300,
      height: 400,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Colors.blue,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.folder_shared, color: Colors.white),
                const SizedBox(width: 8),
                const Text(
                  'Shared Files',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: _pickAndShareFile,
                  icon: const Icon(Icons.add, color: Colors.white),
                  tooltip: 'Share File',
                ),
              ],
            ),
          ),

          // Upload Progress
          if (_isUploading)
            Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    'Uploading: $_uploadingFileName',
                    style: const TextStyle(fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: _uploadProgress),
                  Text(
                    '${(_uploadProgress * 100).toInt()}%',
                    style: const TextStyle(fontSize: 10),
                  ),
                ],
              ),
            ),

          // Files List
          Expanded(
            child: widget.sharedFiles.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.folder_open, size: 48, color: Colors.grey),
                        SizedBox(height: 8),
                        Text(
                          'No files shared yet',
                          style: TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: widget.sharedFiles.length,
                    itemBuilder: (context, index) {
                      final file = widget.sharedFiles[index];
                      return _buildFileCard(file);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  /// Build file card widget
  Widget _buildFileCard(SharedFile file) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: _buildFileIcon(file),
        title: Text(
          file.fileName,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Size: ${file.formattedSize}',
              style: const TextStyle(fontSize: 12),
            ),
            Text(
              'By: ${file.uploadedBy}',
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) => _handleFileAction(value, file),
          itemBuilder: (context) => [
            if (file.isImage)
              const PopupMenuItem(
                value: 'preview',
                child: Row(
                  children: [
                    Icon(Icons.preview, size: 16),
                    SizedBox(width: 8),
                    Text('Preview'),
                  ],
                ),
              ),
            const PopupMenuItem(
              value: 'download',
              child: Row(
                children: [
                  Icon(Icons.download, size: 16),
                  SizedBox(width: 8),
                  Text('Download'),
                ],
              ),
            ),
            if (file.uploadedBy == widget.userId)
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, size: 16, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Delete', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
          ],
        ),
        onTap: () => _handleFileTap(file),
      ),
    );
  }

  /// Build file type icon
  Widget _buildFileIcon(SharedFile file) {
    IconData iconData;
    Color iconColor;

    if (file.isImage) {
      iconData = Icons.image;
      iconColor = Colors.green;
    } else if (file.isPdf) {
      iconData = Icons.picture_as_pdf;
      iconColor = Colors.red;
    } else if (file.isDocument) {
      iconData = Icons.description;
      iconColor = Colors.blue;
    } else {
      iconData = Icons.insert_drive_file;
      iconColor = Colors.grey;
    }

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: iconColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(iconData, color: iconColor, size: 24),
    );
  }

  /// Pick and share file
  Future<void> _pickAndShareFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final pickedFile = result.files.first;
        final file = File(pickedFile.path!);

        setState(() {
          _isUploading = true;
          _uploadProgress = 0.0;
          _uploadingFileName = pickedFile.name;
        });

        // Upload to Firebase
        final uploadResult = await FileUploadService.instance.uploadFile(
          file: file,
          userId: widget.userId,
          sessionId: widget.sessionId,
          onProgress: (progress) {
            setState(() {
              _uploadProgress = progress;
            });
          },
        );

        setState(() {
          _isUploading = false;
        });

        if (uploadResult.success && uploadResult.sharedFile != null) {
          // Share via RTM
          await RTMService.instance.sendFile(uploadResult.sharedFile!);
          widget.onFileShared(uploadResult.sharedFile!);

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('File "${pickedFile.name}" shared successfully!'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Failed to upload file: ${uploadResult.error}'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
    } catch (e) {
      setState(() {
        _isUploading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error picking file: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Handle file tap
  void _handleFileTap(SharedFile file) {
    if (file.isImage) {
      _previewImage(file);
    } else {
      _downloadFile(file);
    }
  }

  /// Handle file actions from popup menu
  void _handleFileAction(String action, SharedFile file) {
    switch (action) {
      case 'preview':
        _previewImage(file);
        break;
      case 'download':
        _downloadFile(file);
        break;
      case 'delete':
        _deleteFile(file);
        break;
    }
  }

  /// Preview image file
  void _previewImage(SharedFile file) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.8,
            maxHeight: MediaQuery.of(context).size.height * 0.8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBar(
                title: Text(file.fileName),
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                automaticallyImplyLeading: false,
                actions: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Expanded(
                child: InteractiveViewer(
                  child: Image.network(
                    file.downloadUrl ?? file.filePath,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const Center(child: CircularProgressIndicator());
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error, size: 48, color: Colors.red),
                            Text('Failed to load image'),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Download file
  void _downloadFile(SharedFile file) async {
    final url = file.downloadUrl ?? file.filePath;
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cannot open download link'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Delete file
  void _deleteFile(SharedFile file) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete File'),
        content: Text('Are you sure you want to delete "${file.fileName}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();

              // Delete from Firebase Storage
              if (file.downloadUrl != null) {
                await FileUploadService.instance.deleteFile(file.downloadUrl!);
              }

              widget.onFileRemoved(file);

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('File "${file.fileName}" deleted'),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
