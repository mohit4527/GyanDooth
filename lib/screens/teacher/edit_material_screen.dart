import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../../models/material_model.dart';
import '../../providers/material_provider.dart';
import '../../services/session_manager.dart';

class EditMaterialScreen extends ConsumerStatefulWidget {
  final MaterialModel material;

  const EditMaterialScreen({super.key, required this.material});

  @override
  ConsumerState<EditMaterialScreen> createState() => _EditMaterialScreenState();
}

class _EditMaterialScreenState extends ConsumerState<EditMaterialScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _classController;
  late final TextEditingController _subjectController;
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _youtubeLinkController;

  late String _selectedContentType;
  late String? _selectedTopic;
  File? _selectedVideoFile;
  File? _selectedPdfFile;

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

  final List<String> _contentTypeOptions = ['public', 'private'];

  @override
  void initState() {
    super.initState();
    // Initialize controllers with existing material data
    _classController = TextEditingController(
      text: widget.material.className ?? '',
    );
    _subjectController = TextEditingController(text: widget.material.subject);
    _titleController = TextEditingController(text: widget.material.title);
    _descriptionController = TextEditingController(
      text: widget.material.description,
    );
    _youtubeLinkController = TextEditingController(
      text: widget.material.youtubeLink ?? '',
    );
    _selectedContentType = widget.material.contentType;
    _selectedTopic = widget.material.topic;
  }

  @override
  void dispose() {
    _classController.dispose();
    _subjectController.dispose();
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

  Future<void> _updateMaterial() async {
    if (!_formKey.currentState!.validate()) return;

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

    final success = await ref
        .read(materialProvider.notifier)
        .updateMaterial(
          materialId: widget.material.id,
          token: token,
          className: _classController.text.trim(),
          subject: _subjectController.text.trim(),
          topic: _selectedTopic,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          youtubeLink: _youtubeLinkController.text.trim().isEmpty
              ? null
              : _youtubeLinkController.text.trim(),
          contentType: _selectedContentType,
          videoFile: _selectedVideoFile,
          pdfFile: _selectedPdfFile,
        );

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Material updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    }
  }

  InputDecoration _buildInputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE11D48), width: 2),
      ),
      filled: true,
      fillColor: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    final materialState = ref.watch(materialProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F5),
      appBar: AppBar(
        title: const Text(
          'Edit Material',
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.edit, color: Colors.white, size: 24),
                        const SizedBox(width: 12),
                        const Text(
                          "✏️ Update Material",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Edit: ${widget.material.title}",
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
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
                          value: _classController.text.isNotEmpty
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
                          value: _subjectController.text.isNotEmpty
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

                        // Topic Dropdown
                        DropdownButtonFormField<String>(
                          decoration: _buildInputDecoration('Topic Type'),
                          value: _selectedTopic,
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

                        // YouTube Link
                        if (widget.material.type == 'video')
                          TextFormField(
                            controller: _youtubeLinkController,
                            decoration: _buildInputDecoration(
                              'YouTube Link (Optional)',
                            ),
                          ),
                        if (widget.material.type == 'video')
                          const SizedBox(height: 16),

                        // Content Type
                        DropdownButtonFormField<String>(
                          decoration: _buildInputDecoration('Content Type'),
                          value: _selectedContentType,
                          items: _contentTypeOptions.map((type) {
                            return DropdownMenuItem(
                              value: type,
                              child: Text(type.toUpperCase()),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedContentType = value!;
                            });
                          },
                        ),
                        const SizedBox(height: 20),

                        // File Upload Section
                        const Divider(),
                        const SizedBox(height: 16),
                        const Text(
                          "Replace Files (Optional)",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Color(0xFFE11D48),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Video Upload (if material type is video)
                        if (widget.material.type == 'video')
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE11D48).withOpacity(0.05),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFE11D48).withOpacity(0.3),
                              ),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  _selectedVideoFile != null
                                      ? Icons.check_circle
                                      : Icons.videocam,
                                  size: 40,
                                  color: _selectedVideoFile != null
                                      ? Colors.green
                                      : const Color(0xFFE11D48),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _selectedVideoFile != null
                                      ? 'New Video Selected ✓'
                                      : 'Current: ${widget.material.videoUrl?.split('/').last ?? "No video"}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[700],
                                    fontWeight: FontWeight.w500,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton.icon(
                                  onPressed: _pickVideoFromGallery,
                                  icon: const Icon(Icons.upload_file),
                                  label: const Text('Replace Video'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFE11D48),
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),

                        if (widget.material.type == 'video')
                          const SizedBox(height: 16),

                        // PDF Upload (if material type is pdf)
                        if (widget.material.type == 'pdf')
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF97316).withOpacity(0.05),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFF97316).withOpacity(0.3),
                              ),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  _selectedPdfFile != null
                                      ? Icons.check_circle
                                      : Icons.picture_as_pdf,
                                  size: 40,
                                  color: _selectedPdfFile != null
                                      ? Colors.green
                                      : const Color(0xFFF97316),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _selectedPdfFile != null
                                      ? 'New PDF Selected ✓'
                                      : 'Current: ${widget.material.pdfUrl?.split('/').last ?? "No PDF"}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[700],
                                    fontWeight: FontWeight.w500,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton.icon(
                                  onPressed: _pickPdfFile,
                                  icon: const Icon(Icons.upload_file),
                                  label: const Text('Replace PDF'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFF97316),
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Update Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: materialState.isUploading ? null : _updateMaterial,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE11D48),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 3,
                  ),
                  child: materialState.isUploading
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Updating...',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        )
                      : const Text(
                          'Update Material',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
