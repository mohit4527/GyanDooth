import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:gyan_dooth/screens/teacher/teacher_tests_screen.dart';
import 'package:gyan_dooth/services/session_manager.dart';
import '../../models/test_model.dart';
import '../../providers/test_provider.dart';
import '../../providers/my_students_provider.dart';
import '../../models/my_student_model.dart';

class UploadTestScreen extends ConsumerStatefulWidget {
  const UploadTestScreen({super.key});

  @override
  ConsumerState<UploadTestScreen> createState() => _UploadTestScreenState();
}

class _UploadTestScreenState extends ConsumerState<UploadTestScreen> {
  final _formKey = GlobalKey<FormState>();

  String title = '';
  String description = '';
  String subject = '';
  DateTime? selectedDate;
  String duration = '';
  List<String> assignedTo = [];
  String? questionFilePath;
  bool isSubmitting = false;

  final List<String> subjects = [
    "Mathematics",
    "Science",
    "English",
    "Social Science",
  ];
  List<MyStudent> allStudents = [];
  List<MyStudent> selectedStudents = [];

  @override
  void initState() {
    super.initState();
    _fetchStudents();
  }

  Future<void> _fetchStudents() async {
    final token = await SessionManager.getUserToken();
    if (token != null) {
      await ref.read(myStudentsProvider.notifier).fetchMyStudents(token);
      final state = ref.read(myStudentsProvider);
      setState(() {
        allStudents = state.students;
      });
    }
  }

  Future<void> pickFile() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    if (result != null && result.files.single.path != null) {
      setState(() {
        questionFilePath = result.files.single.path;
      });
    }
  }

  Future<void> pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  Future<void> submit(String token) async {
    if (!_formKey.currentState!.validate() || questionFilePath == null) return;
    _formKey.currentState!.save();

    setState(() => isSubmitting = true);

    final request = TestUploadRequest(
      title: title,
      description: description,
      subject: subject,
      date: selectedDate?.toIso8601String() ?? '',
      duration: duration,
      assignedTo: assignedTo,
      questionFilePath: questionFilePath!,
    );

    await ref.read(testUploadProvider.notifier).uploadTest(token, request);
    setState(() => isSubmitting = false);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(testUploadProvider);
    final studentsState = ref.watch(myStudentsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Upload Test')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Title
              TextFormField(
                decoration: const InputDecoration(labelText: 'Title'),
                onSaved: (v) => title = v ?? '',
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),

              // Description
              TextFormField(
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 2,
                onSaved: (v) => description = v ?? '',
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),

              // Subject Dropdown
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Subject'),
                items: subjects
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => subject = v ?? '',
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),

              // Date Picker
              InkWell(
                onTap: () => pickDate(context),
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Date'),
                  child: Text(
                    selectedDate != null
                        ? "${selectedDate!.year}-${selectedDate!.month}-${selectedDate!.day}"
                        : "Select Date",
                    style: TextStyle(
                      color: selectedDate == null ? Colors.grey : Colors.black,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Duration
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Duration (minutes)',
                ),
                keyboardType: TextInputType.number,
                onSaved: (v) => duration = v ?? '',
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),

              // Multi-select Assigned To
              InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Assign To Students',
                ),
                child: studentsState.isLoading
                    ? const LinearProgressIndicator()
                    : studentsState.error != null
                    ? Text(
                        'Error: ${studentsState.error}',
                        style: const TextStyle(color: Colors.red),
                      )
                    : Wrap(
                        spacing: 8,
                        children: allStudents.map((student) {
                          final isSelected = selectedStudents.contains(student);
                          return FilterChip(
                            label: Text(student.name),
                            selected: isSelected,
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  selectedStudents.add(student);
                                } else {
                                  selectedStudents.remove(student);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
              ),
              const SizedBox(height: 12),

              // File Picker
              ElevatedButton.icon(
                icon: const Icon(Icons.attach_file),
                label: Text(
                  questionFilePath == null
                      ? 'Pick Question File'
                      : 'File Selected',
                ),
                onPressed: pickFile,
              ),
              if (questionFilePath != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    File(questionFilePath!).path.split('/').last,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              const SizedBox(height: 24),

              // Status
              if (state.isLoading || isSubmitting)
                const Center(child: CircularProgressIndicator()),
              if (state.error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    state.error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              if (state.response != null && state.response!.success)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    '✅ Test uploaded successfully!',
                    style: TextStyle(color: theme.primaryColor),
                  ),
                ),

              // Submit Button
              ElevatedButton(
                onPressed: (state.isLoading || isSubmitting)
                    ? null
                    : () async {
                        final token = await SessionManager.getUserToken();
                        if (token != null) {
                          // Convert selected student objects to their IDs
                          assignedTo = selectedStudents
                              .map((s) => s.id)
                              .toList();
                          submit(token);
                        }
                      },
                child: const Text('Upload Test'),
              ),
              const SizedBox(height: 16),
              // Get Test Button
              ElevatedButton.icon(
                icon: const Icon(Icons.list_alt),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  textStyle: const TextStyle(fontWeight: FontWeight.bold),
                ),
                label: const Text('Get My Tests'),
                onPressed: () async {
                  final token = await SessionManager.getUserToken();
                  if (!mounted || token == null) return;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => TeacherTestsScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
