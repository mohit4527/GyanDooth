import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../../models/material_model.dart';
import '../../providers/material_provider.dart';
import '../../services/session_manager.dart';

class UploadMaterialScreen extends ConsumerStatefulWidget {
  const UploadMaterialScreen({super.key});

  @override
  ConsumerState<UploadMaterialScreen> createState() =>
      _UploadMaterialScreenState();
}

class _UploadMaterialScreenState extends ConsumerState<UploadMaterialScreen> {
  final _formKey = GlobalKey<FormState>();
  final _classController = TextEditingController();
  final _subjectController = TextEditingController();
  final _topicController = TextEditingController();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _youtubeLinkController = TextEditingController();

  String _selectedType = 'video';
  String _selectedContentType = 'public';
  String? _selectedTopic;
  File? _selectedVideoFile;
  File? _selectedPdfFile;
  final List<String> _allowedStudents = [];

  // Updated type options to include YouTube Link
  final List<String> _typeOptions = ['video', 'youtube', 'pdf', 'document'];
  final List<String> _contentTypeOptions = ['public', 'private'];
  final List<String> _classes = [
    'Class 1',
    'Class 2',
    'Class 3',
    'Class 4',
    'Class 5',
    'Class 6',
    'Class 7',
    'Class 8',
    'Class 9',
    'Class 10',
    'Class 11',
    'Class 12',
  ];
  final List<String> _subjects = [
    'Math',
    'Physics',
    'Chemistry',
    'Biology',
    'English',
    'History',
  ];
  final List<String> _studentTopics = [
    "One Video Overview",
    "Zero to Hero",
    "Study Guide",
    "Chapter Overview",
    "Important Questions",
    "Formula Sheet",
    "Concept Builder",
    "Quick Revision",
    "Previous Year Papers",
    "Doubt Solving Session",
    "Assignment Practice",
    "MCQ Test Series",
    "Crash Course",
    "Topic-wise Explanation",
    "Step-by-Step Solutions",
    "Exam Preparation Tips",
    "Interactive Quiz",
    "Daily Challenge",
    "Notes & Summaries",
    "Live Class Recording",
  ];

  @override
  void dispose() {
    _classController.dispose();
    _subjectController.dispose();
    _topicController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _youtubeLinkController.dispose();
    super.dispose();
  }

  Future<void> _pickVideoFromGallery() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? video = await picker.pickVideo(source: ImageSource.gallery);

      if (video != null) {
        setState(() {
          _selectedVideoFile = File(video.path);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Video selected: ${video.name}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error selecting video: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _pickPdfFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _selectedPdfFile = File(result.files.single.path!);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF selected: ${result.files.single.name}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error selecting PDF: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _uploadMaterial() async {
    if (!_formKey.currentState!.validate()) return;

    // Validate based on selected type
    if (_selectedType == 'video' && _selectedVideoFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a video file'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedType == 'youtube' &&
        _youtubeLinkController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a YouTube link'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedType == 'pdf' && _selectedPdfFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a PDF file'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final token = await SessionManager.getUserToken();
    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login again'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // For YouTube links, set type as 'video' in the backend
    final request = MaterialRequest(
      className: _classController.text.trim().isNotEmpty
          ? _classController.text.trim()
          : null,
      subject: _subjectController.text.trim(),
      topic: _selectedTopic ?? '',
      type: _selectedType == 'youtube' ? 'video' : _selectedType,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      contentType: _selectedContentType,
      youtubeLink: _selectedType == 'youtube'
          ? _youtubeLinkController.text.trim()
          : null,
      allowedStudents: _selectedContentType == 'private'
          ? _allowedStudents
          : null,
    );

    final success = await ref
        .read(materialProvider.notifier)
        .uploadMaterialWithFiles(
          request: request,
          token: token,
          videoFile: _selectedType == 'video' ? _selectedVideoFile : null,
          pdfFile: _selectedPdfFile,
        );

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Material uploaded successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    }
  }

  String _getTypeDisplayName(String type) {
    switch (type) {
      case 'video':
        return 'VIDEO FILE';
      case 'youtube':
        return 'YOUTUBE LINK';
      case 'pdf':
        return 'PDF';
      case 'document':
        return 'DOCUMENT';
      default:
        return type.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    final materialState = ref.watch(materialProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F5),
      appBar: AppBar(
        title: const Text(
          'Upload Material',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFE11D48), Color(0xFFF97316)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // Header Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE11D48), Color(0xFFF97316)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "📤 Upload Learning Material",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      "Share educational content with your students",
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Form Card
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Material Details",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Color(0xFFE11D48),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Class Dropdown
                        DropdownButtonFormField<String>(
                          decoration: _buildInputDecoration('Class'),
                          initialValue: _classController.text.isNotEmpty
                              ? _classController.text
                              : null,
                          items: _classes.map((className) {
                            return DropdownMenuItem(
                              value: className,
                              child: Text(className),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _classController.text = value ?? '';
                            });
                          },
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please select a class';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Subject Dropdown
                        DropdownButtonFormField<String>(
                          decoration: _buildInputDecoration('Subject'),
                          initialValue: _subjectController.text.isNotEmpty
                              ? _subjectController.text
                              : null,
                          items: _subjects.map((subject) {
                            return DropdownMenuItem(
                              value: subject,
                              child: Text(subject),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _subjectController.text = value ?? '';
                            });
                          },
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please select a subject';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Topic
                        DropdownButtonFormField<String>(
                          decoration: _buildInputDecoration('Topic Type'),
                          initialValue: _selectedTopic,
                          items: _studentTopics.map((type) {
                            return DropdownMenuItem(
                              value: type,
                              child: Text(type),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedTopic = value!;
                            });
                          },
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please select a topic';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Type Dropdown - Now includes YouTube Link
                        DropdownButtonFormField<String>(
                          decoration: _buildInputDecoration('Material Type'),
                          initialValue: _selectedType,
                          items: _typeOptions.map((type) {
                            return DropdownMenuItem(
                              value: type,
                              child: Text(_getTypeDisplayName(type)),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedType = value!;
                              // Clear file selections when type changes
                              _selectedVideoFile = null;
                              _selectedPdfFile = null;
                              _youtubeLinkController.clear();
                            });
                          },
                        ),
                        const SizedBox(height: 16),

                        // Title
                        TextFormField(
                          controller: _titleController,
                          decoration: _buildInputDecoration('Title'),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter a title';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Description
                        TextFormField(
                          controller: _descriptionController,
                          decoration: _buildInputDecoration('Description'),
                          maxLines: 3,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter a description';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Content Type
                        DropdownButtonFormField<String>(
                          decoration: _buildInputDecoration('Content Type'),
                          initialValue: _selectedContentType,
                          items: _contentTypeOptions.map((type) {
                            return DropdownMenuItem(
                              value: type,
                              child: Text(type.toUpperCase()),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedContentType = value!;
                              if (value == 'public') {
                                _allowedStudents.clear();
                              }
                            });
                          },
                        ),
                        const SizedBox(height: 20),

                        // File/Link Selection Section
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey[50],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey[300]!),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _selectedType == 'youtube'
                                    ? '🔗 Enter YouTube Link'
                                    : 'Select ${_selectedType.toUpperCase()} File',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFE11D48),
                                ),
                              ),
                              const SizedBox(height: 12),

                              // YouTube Link Input
                              if (_selectedType == 'youtube') ...[
                                TextFormField(
                                  controller: _youtubeLinkController,
                                  decoration:
                                      _buildInputDecoration(
                                        'YouTube Link',
                                      ).copyWith(
                                        prefixIcon: const Icon(
                                          Icons.link,
                                          color: Color(0xFFE11D48),
                                        ),
                                        hintText:
                                            'https://www.youtube.com/watch?v=...',
                                      ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter a YouTube link';
                                    }
                                    if (!value.contains('youtube.com') &&
                                        !value.contains('youtu.be')) {
                                      return 'Please enter a valid YouTube link';
                                    }
                                    return null;
                                  },
                                ),
                              ],

                              // Video File Upload
                              if (_selectedType == 'video') ...[
                                if (_selectedVideoFile != null) ...[
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.green[50],
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: Colors.green[200]!,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.videocam,
                                          color: Colors.green,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Video: ${_selectedVideoFile!.path.split('/').last}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: () {
                                            setState(() {
                                              _selectedVideoFile = null;
                                            });
                                          },
                                          icon: const Icon(
                                            Icons.close,
                                            color: Colors.red,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                ],
                                ElevatedButton.icon(
                                  onPressed: _pickVideoFromGallery,
                                  icon: const Icon(Icons.video_library),
                                  label: const Text(
                                    'Select Video from Gallery',
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFE11D48),
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(
                                      double.infinity,
                                      48,
                                    ),
                                  ),
                                ),
                              ],

                              // PDF Selection
                              if (_selectedType == 'pdf') ...[
                                if (_selectedPdfFile != null) ...[
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.blue[50],
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: Colors.blue[200]!,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.picture_as_pdf,
                                          color: Colors.blue,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'PDF: ${_selectedPdfFile!.path.split('/').last}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: () {
                                            setState(() {
                                              _selectedPdfFile = null;
                                            });
                                          },
                                          icon: const Icon(
                                            Icons.close,
                                            color: Colors.red,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                ],
                                ElevatedButton.icon(
                                  onPressed: _pickPdfFile,
                                  icon: const Icon(Icons.attach_file),
                                  label: const Text('Select PDF File'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blue,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(
                                      double.infinity,
                                      48,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Upload Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: materialState.isUploading
                                ? null
                                : _uploadMaterial,
                            icon: materialState.isUploading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : const Icon(Icons.cloud_upload),
                            label: Text(
                              materialState.isUploading
                                  ? 'Uploading...'
                                  : 'Upload Material',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF97316),
                              foregroundColor: Colors.white,
                              minimumSize: const Size(double.infinity, 56),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),

                        // Error Display
                        if (materialState.uploadError != null) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.red[50],
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.red[200]!),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error, color: Colors.red),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    materialState.uploadError!,
                                    style: TextStyle(color: Colors.red[800]),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.grey[50],
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE11D48), width: 2),
      ),
    );
  }
}
