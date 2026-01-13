import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart' as fp;
import 'package:image_picker/image_picker.dart';
import '../../../../core/enums.dart';
import '../../data/models/shared_file.dart';

class FileBrowserWidget extends StatefulWidget {
  final Function(SharedFile) onFileSelected;
  final String currentUserId;

  const FileBrowserWidget({
    super.key,
    required this.onFileSelected,
    required this.currentUserId,
  });

  @override
  State<FileBrowserWidget> createState() => _FileBrowserWidgetState();
}

class _FileBrowserWidgetState extends State<FileBrowserWidget> {
  final ImagePicker _imagePicker = ImagePicker();
  bool _isUploading = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Colors.grey, width: 0.5),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.folder_open, color: Colors.blue),
                const SizedBox(width: 12),
                const Text(
                  'Select File to Share',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),

          // File type options
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  if (_isUploading) ...[
                    const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text('Preparing file...'),
                        ],
                      ),
                    ),
                  ] else ...[
                    // Quick access buttons
                    _buildFileTypeSection(
                      'Documents',
                      Icons.description,
                      Colors.red,
                      [
                        _buildFileTypeButton(
                          'PDF Files',
                          Icons.picture_as_pdf,
                          _pickPdfFile,
                        ),
                        _buildFileTypeButton(
                          'PowerPoint',
                          Icons.slideshow,
                          _pickPptFile,
                        ),
                        _buildFileTypeButton(
                          'Word Documents',
                          Icons.article,
                          _pickDocFile,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _buildFileTypeSection('Images', Icons.image, Colors.green, [
                      _buildFileTypeButton(
                        'Camera',
                        Icons.camera_alt,
                        _takePhoto,
                      ),
                      _buildFileTypeButton(
                        'Gallery',
                        Icons.photo_library,
                        _pickFromGallery,
                      ),
                    ]),
                    const SizedBox(height: 24),
                    _buildFileTypeSection(
                      'All Files',
                      Icons.folder,
                      Colors.orange,
                      [
                        _buildFileTypeButton(
                          'Browse Files',
                          Icons.folder_open,
                          _pickAnyFile,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileTypeSection(
    String title,
    IconData icon,
    Color color,
    List<Widget> buttons,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...buttons,
        ],
      ),
    );
  }

  Widget _buildFileTypeButton(String label, IconData icon, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: Colors.grey.shade700),
              const SizedBox(width: 12),
              Text(label, style: const TextStyle(fontSize: 14)),
              const Spacer(),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Colors.grey.shade400,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // File picking methods
  Future<void> _pickPdfFile() async {
    setState(() => _isUploading = true);
    try {
      fp.FilePickerResult? result = await fp.FilePicker.platform.pickFiles(
        type: fp.FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (result != null) {
        await _processFile(result.files.single);
      }
    } catch (e) {
      _showError('Error picking PDF: $e');
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _pickPptFile() async {
    setState(() => _isUploading = true);
    try {
      fp.FilePickerResult? result = await fp.FilePicker.platform.pickFiles(
        type: fp.FileType.custom,
        allowedExtensions: ['ppt', 'pptx'],
      );
      if (result != null) {
        await _processFile(result.files.single);
      }
    } catch (e) {
      _showError('Error picking PowerPoint: $e');
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _pickDocFile() async {
    setState(() => _isUploading = true);
    try {
      fp.FilePickerResult? result = await fp.FilePicker.platform.pickFiles(
        type: fp.FileType.custom,
        allowedExtensions: ['doc', 'docx'],
      );
      if (result != null) {
        await _processFile(result.files.single);
      }
    } catch (e) {
      _showError('Error picking document: $e');
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _takePhoto() async {
    setState(() => _isUploading = true);
    try {
      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
      );
      if (photo != null) {
        final file = File(photo.path);
        final platformFile = fp.PlatformFile(
          name: photo.name,
          path: photo.path,
          size: await file.length(),
        );
        await _processFile(platformFile);
      }
    } catch (e) {
      _showError('Error taking photo: $e');
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _pickFromGallery() async {
    setState(() => _isUploading = true);
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
      );
      if (image != null) {
        final file = File(image.path);
        final platformFile = fp.PlatformFile(
          name: image.name,
          path: image.path,
          size: await file.length(),
        );
        await _processFile(platformFile);
      }
    } catch (e) {
      _showError('Error picking from gallery: $e');
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _pickAnyFile() async {
    setState(() => _isUploading = true);
    try {
      fp.FilePickerResult? result = await fp.FilePicker.platform.pickFiles();
      if (result != null) {
        await _processFile(result.files.single);
      }
    } catch (e) {
      _showError('Error picking file: $e');
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _processFile(fp.PlatformFile platformFile) async {
    if (platformFile.path == null) {
      _showError('File path is invalid');
      return;
    }

    // Create SharedFile object
    final sharedFile = SharedFile(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      fileName: platformFile.name,
      filePath: platformFile.path!,
      fileType: _getFileType(platformFile.extension ?? ''),
      fileSize: platformFile.size,
      uploadedBy: widget.currentUserId,
      uploadTime: DateTime.now(),
      status: FileShareStatus.uploaded,
    );

    // Return the file
    Navigator.pop(context);
    widget.onFileSelected(sharedFile);
  }

  SuperBoardFileType _getFileType(String extension) {
    switch (extension.toLowerCase()) {
      case 'pdf':
        return SuperBoardFileType.pdf;
      case 'ppt':
      case 'pptx':
        return SuperBoardFileType.ppt;
      case 'doc':
      case 'docx':
        return SuperBoardFileType.doc;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'bmp':
      case 'webp':
        return SuperBoardFileType.image;
      default:
        return SuperBoardFileType.unknown;
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }
}
