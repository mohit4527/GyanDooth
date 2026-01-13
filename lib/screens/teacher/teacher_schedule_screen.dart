import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../services/session_manager.dart';
import '../../services/teacher_class_delete_service.dart';

import '../../models/my_student_model.dart';
import '../../providers/classroom_provider.dart';
import '../../providers/teacher_class_provider.dart';
import '../../services/my_students_api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';

class TeacherScheduleScreen extends ConsumerWidget {
  const TeacherScheduleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(teacherClassProvider);
    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              const SectionTitle(
                icon: Icons.calendar_today,
                title: 'Class Schedule',
              ),
              const SizedBox(height: 16),
              // Dynamic Schedule List
              Expanded(
                child: state.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : state.error != null
                    ? Center(
                        child: Text(
                          state.error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      )
                    : state.classes.isEmpty
                    ? const Center(child: Text('No scheduled classes found.'))
                    : ListView.separated(
                        itemCount: state.classes.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 16),
                        itemBuilder: (context, idx) {
                          final c = state.classes[idx];
                          final startDate = DateFormat(
                            'EEE, MMM d',
                          ).format(c.startTime);
                          final startTime = DateFormat(
                            'hh:mm a',
                          ).format(c.startTime);
                          return Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            elevation: 4,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          c.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 18,
                                          ),
                                        ),
                                      ),
                                      Chip(
                                        backgroundColor: AppColors.primary
                                            .withOpacity(0.1),
                                        label: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.schedule,
                                              size: 16,
                                              color: AppColors.primary,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              startTime,
                                              style: const TextStyle(
                                                color: AppColors.primary,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                        ),
                                        tooltip: 'Delete Class',
                                        onPressed: () async {
                                          final confirm = await showDialog<bool>(
                                            context: context,
                                            builder: (ctx) => AlertDialog(
                                              title: const Text('Delete Class'),
                                              content: const Text(
                                                'Are you sure you want to delete this class?',
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(ctx, false),
                                                  child: const Text('No'),
                                                ),
                                                ElevatedButton(
                                                  onPressed: () =>
                                                      Navigator.pop(ctx, true),
                                                  style:
                                                      ElevatedButton.styleFrom(
                                                        backgroundColor:
                                                            Colors.red,
                                                      ),
                                                  child: const Text('Yes'),
                                                ),
                                              ],
                                            ),
                                          );
                                          if (confirm == true) {
                                            final result =
                                                await TeacherClassDeleteService.deleteClass(
                                                  c.id,
                                                );
                                            if (result.success) {
                                              ref
                                                  .read(
                                                    teacherClassProvider
                                                        .notifier,
                                                  )
                                                  .fetchClasses();
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(result.message),
                                                ),
                                              );
                                            } else {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(result.message),
                                                ),
                                              );
                                            }
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Subject: ${c.subject}',
                                    style: const TextStyle(
                                      color: Colors.blueGrey,
                                    ),
                                  ),
                                  Text(
                                    'Date: $startDate',
                                    style: const TextStyle(
                                      color: Colors.blueGrey,
                                    ),
                                  ),
                                  Text(
                                    'Duration: ${c.duration} min',
                                    style: const TextStyle(
                                      color: Colors.blueGrey,
                                    ),
                                  ),
                                  if (c.description.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        c.description,
                                        style: TextStyle(
                                          color: Colors.grey.shade700,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ),
                                  if (c.liveLink.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: TextButton.icon(
                                        icon: const Icon(
                                          Icons.link,
                                          color: AppColors.primary,
                                        ),
                                        label: const Text(
                                          'Join Live',
                                          style: TextStyle(
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        onPressed:
                                            () {}, // TODO: implement join
                                      ),
                                    ),
                                  if (c.attachments.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Wrap(
                                        spacing: 8,
                                        children: c.attachments
                                            .map(
                                              (a) => OutlinedButton.icon(
                                                icon: Icon(
                                                  a.fileType == 'pdf'
                                                      ? Icons.picture_as_pdf
                                                      : Icons.attach_file,
                                                  color: AppColors.primary,
                                                ),
                                                label: Text(
                                                  a.fileType.toUpperCase(),
                                                ),
                                                onPressed:
                                                    () {}, // TODO: implement open
                                              ),
                                            )
                                            .toList(),
                                      ),
                                    ),
                                  if (c.students.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 10),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Icon(
                                            Icons.group,
                                            color: AppColors.primary,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Wrap(
                                              spacing: 8,
                                              runSpacing: 4,
                                              children: c.students
                                                  .map(
                                                    (s) => Chip(
                                                      label: Text(
                                                        s.name,
                                                        style: const TextStyle(
                                                          fontSize: 13,
                                                        ),
                                                      ),
                                                      backgroundColor: AppColors
                                                          .primary
                                                          .withOpacity(0.08),
                                                    ),
                                                  )
                                                  .toList(),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              // Add Schedule Button
              Padding(
                padding: const EdgeInsets.only(top: 16.0),
                child: ElevatedButton.icon(
                  onPressed: () => _showAddScheduleDialog(context, ref),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text(
                    'Add New Schedule',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => ref.read(teacherClassProvider.notifier).fetchClasses(),
        child: const Icon(Icons.refresh),
      ),
    );
  }

  Widget _buildScheduleCard(
    String topic,
    String date,
    String time,
    VoidCallback onGoLive,
  ) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          gradient: AppColors.lightGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [AppColors.defaultShadow],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topic,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$date • $time',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: onGoLive,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: const Text('Go Live'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddScheduleDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => _AddScheduleDialog(ref: ref),
    );
  }
}

class _AddScheduleDialog extends StatefulWidget {
  final WidgetRef ref;
  const _AddScheduleDialog({required this.ref});
  @override
  State<_AddScheduleDialog> createState() => _AddScheduleDialogState();
}

class _AddScheduleDialogState extends State<_AddScheduleDialog> {
  final _formKey = GlobalKey<FormState>();
  String? _title, _description, _subject, _liveLink;
  DateTime? _startTime;
  int? _duration;
  List<MyStudent> _students = [];
  final List<String> _selectedStudentIds = [];
  File? _attachment;
  bool _loadingStudents = true;
  String? _studentsError;

  @override
  void initState() {
    super.initState();
    _fetchStudents();
  }

  Future<void> _fetchStudents() async {
    setState(() {
      _loadingStudents = true;
    });
    try {
      final token = await SessionManager.getUserToken();
      final students = await MyStudentsApiService.fetchMyStudents(token ?? '');
      setState(() {
        _students = students;
        _loadingStudents = false;
      });
    } catch (e) {
      setState(() {
        _studentsError = 'Failed to load students.';
        _loadingStudents = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.ref.watch(classroomScheduleProvider);
    final notifier = widget.ref.read(classroomScheduleProvider.notifier);
    return AlertDialog(
      title: const Text('Add New Schedule'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                decoration: const InputDecoration(labelText: 'Title'),
                onSaved: (v) => _title = v,
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                decoration: const InputDecoration(labelText: 'Description'),
                onSaved: (v) => _description = v,
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                decoration: const InputDecoration(labelText: 'Subject'),
                onSaved: (v) => _subject = v,
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              _loadingStudents
                  ? const CircularProgressIndicator()
                  : _studentsError != null
                  ? Text(
                      _studentsError!,
                      style: const TextStyle(color: Colors.red),
                    )
                  : DropdownButtonFormField<String>(
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Students (multi-select)',
                      ),
                      items: _students
                          .map(
                            (s) => DropdownMenuItem<String>(
                              value: s.id,
                              child: Text(s.name),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null && !_selectedStudentIds.contains(v)) {
                          setState(() => _selectedStudentIds.add(v));
                        }
                      },
                    ),
              if (_selectedStudentIds.isNotEmpty)
                Wrap(
                  spacing: 6,
                  children: _selectedStudentIds.map((id) {
                    final student = _students.firstWhere(
                      (s) => s.id == id,
                      orElse: () => MyStudent(
                        id: id,
                        name: id,
                        phone: '',
                        classId: '',
                        boardId: '',
                      ),
                    );
                    return Chip(
                      label: Text(student.name),
                      onDeleted: () =>
                          setState(() => _selectedStudentIds.remove(id)),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 12),
              TextFormField(
                decoration: const InputDecoration(labelText: 'Live Link'),
                onSaved: (v) => _liveLink = v,
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _startTime == null
                          ? 'Start Time: Not selected'
                          : 'Start Time: ${_startTime!.toLocal().toString().split(".")[0]}',
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.now(),
                        );
                        if (time != null) {
                          setState(() {
                            _startTime = DateTime(
                              picked.year,
                              picked.month,
                              picked.day,
                              time.hour,
                              time.minute,
                            );
                          });
                        }
                      }
                    },
                    child: const Text('Pick Start Time'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Duration (minutes)',
                ),
                keyboardType: TextInputType.number,
                onSaved: (v) => _duration = int.tryParse(v ?? ''),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _attachment == null
                          ? 'No file selected'
                          : 'File: ${_attachment!.path.split('/').last}',
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      final result = await FilePicker.platform.pickFiles(
                        type: FileType.any,
                      );
                      if (result != null && result.files.single.path != null) {
                        setState(() {
                          _attachment = File(result.files.single.path!);
                        });
                      }
                    },
                    child: const Text('Pick File'),
                  ),
                ],
              ),
              if (state.isLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: CircularProgressIndicator(),
                ),
              if (state.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    state.error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              if (state.success)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'Class scheduled successfully!',
                    style: TextStyle(color: Colors.green),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: state.isLoading
              ? null
              : () async {
                  if (_formKey.currentState!.validate() &&
                      _startTime != null &&
                      _selectedStudentIds.isNotEmpty) {
                    _formKey.currentState!.save();
                    await notifier.scheduleClass(
                      title: _title!,
                      description: _description!,
                      subject: _subject!,
                      students: _selectedStudentIds,
                      liveLink: _liveLink!,
                      startTime: _startTime!,
                      duration: _duration!,
                      attachment: _attachment,
                    );
                    if (widget.ref.read(classroomScheduleProvider).success) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Class scheduled successfully!'),
                        ),
                      );
                    }
                  } else {
                    if (_startTime == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please select a start time.'),
                        ),
                      );
                    }
                    if (_selectedStudentIds.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please select at least one student.'),
                        ),
                      );
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please fill all filed.')),
                    );
                  }
                },
          child: const Text('Add'),
        ),
      ],
    );
  }
}
