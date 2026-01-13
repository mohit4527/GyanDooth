import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gyan_dooth/screens/teacher/view_live_classes_screen.dart';
import 'dart:math';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../services/teacher_service.dart';
import '../../providers/live_classes_list_provider.dart';
import '../../models/live_class_model.dart';
import '../../SuperBoard/core/enums.dart';
import '../../SuperBoard/feature/superboard/presentation/pages/agora_session_page.dart';

class TeacherHostLiveScreen extends ConsumerStatefulWidget {
  const TeacherHostLiveScreen({super.key});

  @override
  ConsumerState<TeacherHostLiveScreen> createState() =>
      _TeacherHostLiveScreenState();
}

class _TeacherHostLiveScreenState extends ConsumerState<TeacherHostLiveScreen> {
  final _topicController = TextEditingController();
  final _dateController = TextEditingController();
  final _timeController = TextEditingController();
  final _endTimeController = TextEditingController();
  final _classLevelController = TextEditingController();
  final _mediumController = TextEditingController();
  final _liveStreamIdController = TextEditingController();
  final _seatsController = TextEditingController();
  bool _enableRecording = false;
  String _selectedMode = 'all';
  List<String> _assignedStudents = [];

  // API-loaded students data
  List<Map<String, dynamic>> _availableStudents = [];
  bool _isLoadingStudents = false;
  String? _studentsError;

  @override
  void initState() {
    super.initState();
    _generateRandomLiveStreamId();
    _loadStudents(); // Load students from API
  }

  // Load students from API
  Future<void> _loadStudents() async {
    setState(() {
      _isLoadingStudents = true;
      _studentsError = null;
    });

    try {
      print('🎓 === LOADING TEACHER\'S STUDENTS FOR CLASS SCHEDULING ===');
      final students = await TeacherService.getMyStudents();
      setState(() {
        _availableStudents = students;
        _isLoadingStudents = false;
      });
      print('✅ Loaded ${students.length} students successfully');
    } catch (e) {
      setState(() {
        _studentsError = e.toString();
        _isLoadingStudents = false;
      });
      print('❌ Failed to load students: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load students: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _generateRandomLiveStreamId() {
    final random = Random();
    final randomNumber =
        1000 + random.nextInt(9000); // Generates 4-digit number
    _liveStreamIdController.text = 'LIVE$randomNumber';
  }

  @override
  Widget build(BuildContext context) {
    final liveClassesState = ref.watch(liveClassesListProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      appBar: AppBar(
        title: const Text('Schedule Class'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ViewLiveClassesScreen(),
                ),
              );
            },
            icon: const Icon(Icons.clear_all),
            tooltip: 'View Scheduled Classes',
          ),
        ],
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              const SectionTitle(
                icon: Icons.video_camera_front,
                title: 'Create Scheduled Classes',
              ),
              const SizedBox(height: 16),

              // Host Live Form
              Expanded(
                child: SingleChildScrollView(
                  child: Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: AppColors.lightGradient,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [AppColors.defaultShadow],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Live Stream ID with refresh button
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Live Stream ID',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      TextField(
                                        controller: _liveStreamIdController,
                                        readOnly: true,
                                        decoration: InputDecoration(
                                          hintText: 'Auto-generated ID',
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                          ),
                                          filled: true,
                                          fillColor: Colors.grey.shade100,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  onPressed: _generateRandomLiveStreamId,
                                  icon: const Icon(
                                    Icons.refresh,
                                    color: AppColors.primary,
                                  ),
                                  tooltip: 'Generate New ID',
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Topic Input
                            const Text(
                              'Topic',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _topicController,
                              decoration: InputDecoration(
                                hintText: 'e.g. Algebra – Quadratic',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                filled: true,
                                fillColor: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Class Level and Medium Row
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Class Level',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      TextField(
                                        controller: _classLevelController,
                                        decoration: InputDecoration(
                                          hintText: 'e.g. Class 10',
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                          ),
                                          filled: true,
                                          fillColor: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Medium',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      TextField(
                                        controller: _mediumController,
                                        decoration: InputDecoration(
                                          hintText: 'e.g. English',
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                          ),
                                          filled: true,
                                          fillColor: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Seats Input
                            const Text(
                              'Number of Seats',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _seatsController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                hintText: 'e.g. 30',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                filled: true,
                                fillColor: Colors.white,
                                prefixIcon: const Icon(Icons.people),
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Mode Selection
                            const Text(
                              'Mode',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedMode,
                              decoration: InputDecoration(
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                filled: true,
                                fillColor: Colors.white,
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'all',
                                  child: Text('all'),
                                ),
                                DropdownMenuItem(
                                  value: 'selected',
                                  child: Text('students'),
                                ),
                              ],
                              onChanged: (value) {
                                setState(() {
                                  _selectedMode = value ?? 'all';
                                  if (_selectedMode == 'all') {
                                    _assignedStudents.clear();
                                  }
                                });
                              },
                            ),
                            const SizedBox(height: 16),

                            // Conditional Student Selection
                            if (_selectedMode == 'selected') ...[
                              Row(
                                children: [
                                  const Text(
                                    'Select Students',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _studentsError != null
                                          ? Colors.red.shade100
                                          : _isLoadingStudents
                                          ? Colors.orange.shade100
                                          : Colors.green.shade100,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: _studentsError != null
                                            ? Colors.red.shade300
                                            : _isLoadingStudents
                                            ? Colors.orange.shade300
                                            : Colors.green.shade300,
                                      ),
                                    ),
                                    child: Text(
                                      _studentsError != null
                                          ? 'API Error'
                                          : _isLoadingStudents
                                          ? 'Loading...'
                                          : 'API Connected (${_availableStudents.length})',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w500,
                                        color: _studentsError != null
                                            ? Colors.red.shade700
                                            : _isLoadingStudents
                                            ? Colors.orange.shade700
                                            : Colors.green.shade700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),

                              // Select All Button and Refresh
                              Row(
                                children: [
                                  ElevatedButton.icon(
                                    onPressed: _availableStudents.isNotEmpty
                                        ? _selectAllStudents
                                        : null,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.cardBackground,
                                      foregroundColor: AppColors.primary,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                    ),
                                    icon: Icon(
                                      _assignedStudents.length ==
                                              _availableStudents.length
                                          ? Icons.check_box
                                          : Icons.check_box_outline_blank,
                                      size: 18,
                                    ),
                                    label: Text(
                                      _assignedStudents.length ==
                                              _availableStudents.length
                                          ? 'Deselect All'
                                          : 'Select All',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // Refresh button
                                  IconButton(
                                    onPressed: _isLoadingStudents
                                        ? null
                                        : _loadStudents,
                                    icon: _isLoadingStudents
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(Icons.refresh),
                                    tooltip: 'Refresh Students',
                                    style: IconButton.styleFrom(
                                      foregroundColor: AppColors.primary,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '${_assignedStudents.length} selected',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Student List with loading state
                              Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: Colors.grey.shade300,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: _isLoadingStudents
                                    ? const Padding(
                                        padding: EdgeInsets.all(20.0),
                                        child: Center(
                                          child: Column(
                                            children: [
                                              CircularProgressIndicator(),
                                              SizedBox(height: 8),
                                              Text('Loading students...'),
                                            ],
                                          ),
                                        ),
                                      )
                                    : _studentsError != null
                                    ? Padding(
                                        padding: const EdgeInsets.all(16.0),
                                        child: Column(
                                          children: [
                                            const Icon(
                                              Icons.error,
                                              color: Colors.red,
                                              size: 32,
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              'Error loading students',
                                              style: TextStyle(
                                                color: Colors.red.shade700,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _studentsError!,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey,
                                              ),
                                              textAlign: TextAlign.center,
                                            ),
                                            const SizedBox(height: 12),
                                            ElevatedButton(
                                              onPressed: _loadStudents,
                                              child: const Text('Retry'),
                                            ),
                                          ],
                                        ),
                                      )
                                    : _availableStudents.isEmpty
                                    ? const Padding(
                                        padding: EdgeInsets.all(20.0),
                                        child: Text(
                                          'No students found. Please add students first.',
                                          style: TextStyle(
                                            color: Colors.grey,
                                            fontSize: 14,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      )
                                    : Column(
                                        children: _availableStudents.map((
                                          student,
                                        ) {
                                          final isSelected = _assignedStudents
                                              .contains(student['id']);
                                          return CheckboxListTile(
                                            value: isSelected,
                                            onChanged: (bool? value) {
                                              setState(() {
                                                if (value == true) {
                                                  _assignedStudents.add(
                                                    student['id']! as String,
                                                  );
                                                } else {
                                                  _assignedStudents.remove(
                                                    student['id'],
                                                  );
                                                }
                                              });
                                            },
                                            title: Text(
                                              student['name']! as String,
                                              style: const TextStyle(
                                                fontSize: 14,
                                              ),
                                            ),
                                            subtitle:
                                                student['phone'] != null &&
                                                    (student['phone'] as String)
                                                        .isNotEmpty
                                                ? Text(
                                                    'Phone: ${student['phone']}',
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: Colors.grey,
                                                    ),
                                                  )
                                                : null,
                                            activeColor: AppColors.primary,
                                            dense: true,
                                          );
                                        }).toList(),
                                      ),
                              ),
                              const SizedBox(height: 16),
                            ],

                            // Date and Time Row
                            const Text(
                              'Start Date & Time',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _dateController,
                                    decoration: InputDecoration(
                                      hintText: 'Select Date',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      filled: true,
                                      fillColor: Colors.white,
                                      suffixIcon: const Icon(
                                        Icons.calendar_today,
                                      ),
                                    ),
                                    readOnly: true,
                                    onTap: () => _selectDate(context),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextField(
                                    controller: _timeController,
                                    decoration: InputDecoration(
                                      hintText: 'Start Time',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      filled: true,
                                      fillColor: Colors.white,
                                      suffixIcon: const Icon(Icons.access_time),
                                    ),
                                    readOnly: true,
                                    onTap: () => _selectTime(context),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // End Time
                            const Text(
                              'End Time',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _endTimeController,
                              decoration: InputDecoration(
                                hintText: 'Select End Time',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                filled: true,
                                fillColor: Colors.white,
                                suffixIcon: const Icon(Icons.access_time),
                              ),
                              readOnly: true,
                              onTap: () => _selectEndTime(context),
                            ),
                            const SizedBox(height: 16),

                            // Recording Option
                            Row(
                              children: [
                                Checkbox(
                                  value: _enableRecording,
                                  onChanged: (value) {
                                    setState(() {
                                      _enableRecording = value ?? false;
                                    });
                                  },
                                  activeColor: AppColors.primary,
                                ),
                                const Text('Enable Recording'),
                              ],
                            ),
                            const SizedBox(height: 24),

                            // Create Slot Button
                            ElevatedButton.icon(
                              onPressed: liveClassesState.isLoading
                                  ? null
                                  : _createHostSlot,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              icon: liveClassesState.isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                      ),
                                    )
                                  : const Icon(Icons.add_circle),
                              label: Text(
                                liveClassesState.isLoading
                                    ? 'Creating...'
                                    : 'Create Class',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),

                            // Error/Success Messages
                            if (liveClassesState.error != null) ...[
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  border: Border.all(
                                    color: Colors.red.shade200,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Error: ${liveClassesState.error}',
                                  style: TextStyle(color: Colors.red.shade700),
                                ),
                              ),
                            ],

                            if (liveClassesState.liveClassesResponse !=
                                null) ...[
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  border: Border.all(
                                    color: Colors.green.shade200,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Scheduled classes loaded successfully',
                                  style: TextStyle(
                                    color: Colors.green.shade700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Live Controls Section
              const SizedBox(height: 16),
              // Card(
              //   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              //   child: Container(
              //     decoration: BoxDecoration(
              //       gradient: AppColors.primaryGradient,
              //       borderRadius: BorderRadius.circular(16),
              //     ),
              //     child: Padding(
              //       padding: const EdgeInsets.all(16.0),
              //       child: Column(
              //         children: [
              //           const Text(
              //             'Live Controls',
              //             style: TextStyle(
              //               color: Colors.white,
              //               fontSize: 18,
              //               fontWeight: FontWeight.bold,
              //             ),
              //           ),
              //           const SizedBox(height: 16),
              //           Row(
              //             mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              //             children: [
              //               _buildControlButton(Icons.mic, 'Mic'),
              //               _buildControlButton(Icons.videocam, 'Camera'),
              //               _buildControlButton(Icons.screen_share, 'Screen'),
              //               _buildControlButton(Icons.chat, 'Chat'),
              //             ],
              //           ),
              //         ],
              //       ),
              //     ),
              //   ),
              // ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _selectDate(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null) {
      _dateController.text = '${date.day}/${date.month}/${date.year}';
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time != null) {
      _timeController.text = time.format(context);
    }
  }

  Future<void> _selectEndTime(BuildContext context) async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now().replacing(hour: TimeOfDay.now().hour + 1),
    );
    if (time != null) {
      _endTimeController.text = time.format(context);
    }
  }

  void _createHostSlot() async {
    if (_liveStreamIdController.text.isEmpty ||
        _topicController.text.isEmpty ||
        _classLevelController.text.isEmpty ||
        _mediumController.text.isEmpty ||
        _seatsController.text.isEmpty ||
        _dateController.text.isEmpty ||
        _timeController.text.isEmpty ||
        _endTimeController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields')),
      );
      return;
    }

    try {
      // Parse seats
      final seats = int.tryParse(_seatsController.text);
      if (seats == null || seats <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a valid number of seats')),
        );
        return;
      }

      // Parse date and time
      final dateParts = _dateController.text.split('/');
      final startTimeParts = _timeController.text.split(':');
      final endTimeParts = _endTimeController.text.split(':');

      final startDateTime = DateTime(
        int.parse(dateParts[2]), // year
        int.parse(dateParts[1]), // month
        int.parse(dateParts[0]), // day
        int.parse(startTimeParts[0]), // hour
        int.parse(startTimeParts[1].split(' ')[0]), // minute
      );

      final endDateTime = DateTime(
        int.parse(dateParts[2]), // year
        int.parse(dateParts[1]), // month
        int.parse(dateParts[0]), // day
        int.parse(endTimeParts[0]), // hour
        int.parse(endTimeParts[1].split(' ')[0]), // minute
      );

      // 📚 === CLASS CREATION DEBUG INFO ===
      print('📚 === CREATING LIVE CLASS ===');
      print('🆔 Live Stream ID: ${_liveStreamIdController.text}');
      print('🎯 Mode: $_selectedMode');
      print('👥 Total Available Students: ${_availableStudents.length}');
      if (_selectedMode == 'selected') {
        print('✅ Selected Students: ${_assignedStudents.length}');
        for (var studentId in _assignedStudents) {
          final student = _availableStudents.firstWhere(
            (s) => s['id'] == studentId,
            orElse: () => {'name': 'Unknown', 'id': studentId},
          );
          print('   👤 ${student['name']} (ID: ${student['id']})');
        }
      } else {
        print('🌍 Mode: All students will receive this class');
      }
      print('📚 === END CLASS INFO ===');

      // Create live class using actual API
      final request = LiveClassRequest(
        liveStreamId: _liveStreamIdController.text,
        mode: _selectedMode,
        assignedStudents: _assignedStudents,
        seats: seats,
        classLevel: _classLevelController.text,
        medium: _mediumController.text,
        topic: _topicController.text,
        startTime: startDateTime,
        endTime: endDateTime,
      );

      try {
        await ref
            .read(liveClassesListProvider.notifier)
            .createLiveClass(request);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Text('✅ Live class created! '),
                TextButton(
                  onPressed: () => _startLiveSession(request.liveStreamId),
                  child: const Text(
                    'START SESSION',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 8),
            action: SnackBarAction(
              label: 'START',
              textColor: Colors.white,
              onPressed: () => _startLiveSession(request.liveStreamId),
            ),
          ),
        );

        // Clear form after successful creation
        _clearForm();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create class: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error parsing date/time: $e')));
    }
  }

  void _selectAllStudents() {
    setState(() {
      if (_assignedStudents.length == _availableStudents.length) {
        // Deselect all
        _assignedStudents.clear();
      } else {
        // Select all
        _assignedStudents = _availableStudents
            .map((student) => student['id']! as String)
            .toList();
      }
    });
  }

  void _startLiveSession(String liveStreamId) {
    // Navigate to live session as host
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            MainSessionPage(role: UserRole.host, joinRoomId: liveStreamId),
      ),
    );
  }

  void _clearForm() {
    _generateRandomLiveStreamId(); // Generate new ID when clearing form
    _topicController.clear();
    _classLevelController.clear();
    _mediumController.clear();
    _seatsController.clear();
    _dateController.clear();
    _timeController.clear();
    _endTimeController.clear();
    setState(() {
      _enableRecording = false;
      _selectedMode = 'all';
      _assignedStudents.clear();
    });
  }

  @override
  void dispose() {
    _topicController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    _endTimeController.dispose();
    _classLevelController.dispose();
    _mediumController.dispose();
    _liveStreamIdController.dispose();
    _seatsController.dispose();
    super.dispose();
  }
}
