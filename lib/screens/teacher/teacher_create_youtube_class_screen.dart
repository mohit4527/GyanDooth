import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:intl/intl.dart';
import '../../models/live_youtube_class_model.dart';
import '../../services/live_youtube_class_service.dart';

class TeacherCreateYouTubeClassScreen extends StatefulWidget {
  final String teacherToken;

  const TeacherCreateYouTubeClassScreen({
    super.key,
    required this.teacherToken,
  });

  @override
  State<TeacherCreateYouTubeClassScreen> createState() =>
      _TeacherCreateYouTubeClassScreenState();
}

class _TeacherCreateYouTubeClassScreenState
    extends State<TeacherCreateYouTubeClassScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _topicController = TextEditingController();
  final _youtubeUrlController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _durationController = TextEditingController(text: '60');

  DateTime _selectedStartTime = DateTime.now().add(Duration(hours: 1));
  String _selectedDifficulty = 'beginner';
  String _selectedSubscriptionType = 'premium';
  bool _requiresSubscription = true;
  bool _isActive = true;
  bool _isCreating = false;
  final List<String> _tags = [];
  final _tagController = TextEditingController();

  final List<String> _subjects = [
    'Mathematics',
    'Physics',
    'Chemistry',
    'Biology',
    'English',
    'Hindi',
    'History',
    'Geography',
    'Computer Science',
    'Economics',
  ];

  final List<String> _difficulties = ['beginner', 'intermediate', 'advanced'];
  final List<String> _subscriptionTypes = ['free', 'basic', 'premium'];

  @override
  void dispose() {
    _subjectController.dispose();
    _topicController.dispose();
    _youtubeUrlController.dispose();
    _descriptionController.dispose();
    _durationController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  Future<void> _createLiveClass() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isCreating = true);

    try {
      // Validate YouTube URL
      final videoId = LiveYouTubeClassService.extractYouTubeVideoId(
        _youtubeUrlController.text.trim(),
      );

      if (videoId == null) {
        Fluttertoast.showToast(msg: '❌ Invalid YouTube URL');
        setState(() => _isCreating = false);
        return;
      }

      // Create live class object
      final liveClass = LiveYouTubeClass(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        teacherId:
            'teacher_${DateTime.now().millisecondsSinceEpoch}', // TODO: Get from session
        teacherName: 'Teacher Name', // TODO: Get from session
        subject: _subjectController.text.trim(),
        topic: _topicController.text.trim(),
        youtubeUrl: _youtubeUrlController.text.trim(),
        thumbnailUrl: LiveYouTubeClassService.getYouTubeThumbnail(videoId),
        startTime: _selectedStartTime,
        endTime: _selectedStartTime.add(
          Duration(minutes: int.parse(_durationController.text)),
        ),
        isActive: _isActive,
        description: _descriptionController.text.trim(),
        tags: _tags,
        difficulty: _selectedDifficulty,
        expectedDuration: int.parse(_durationController.text),
        requiresSubscription: _requiresSubscription,
        subscriptionType: _selectedSubscriptionType,
        createdAt: DateTime.now(),
      );

      // TODO: Send to API
      await _sendToAPI(liveClass);

      // Show success and navigate back
      Fluttertoast.showToast(
        msg: '🎉 Live class created successfully!',
        backgroundColor: Colors.green,
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      Fluttertoast.showToast(msg: '❌ Error creating class: $e');
    } finally {
      setState(() => _isCreating = false);
    }
  }

  Future<void> _sendToAPI(LiveYouTubeClass liveClass) async {
    // TODO: Implement API call
    print('🚀 Creating live class: ${liveClass.toJson()}');

    // Simulate API delay
    await Future.delayed(Duration(seconds: 2));

    // For now, just simulate success
    // In real implementation, make HTTP POST request to your API
  }

  void _addTag() {
    final tag = _tagController.text.trim();
    if (tag.isNotEmpty && !_tags.contains(tag)) {
      setState(() {
        _tags.add(tag);
        _tagController.clear();
      });
    }
  }

  void _removeTag(String tag) {
    setState(() {
      _tags.remove(tag);
    });
  }

  Future<void> _selectStartTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedStartTime,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(Duration(days: 365)),
    );

    if (date != null) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_selectedStartTime),
      );

      if (time != null) {
        setState(() {
          _selectedStartTime = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('📺 Create YouTube Live Class'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        actions: [
          if (_isCreating)
            Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            )
          else
            TextButton(
              onPressed: _createLiveClass,
              child: Text(
                'CREATE',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.all(16),
          children: [
            // YouTube URL Section
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🎥 YouTube Live Stream',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: _youtubeUrlController,
                      decoration: InputDecoration(
                        labelText: 'YouTube URL *',
                        hintText: 'https://youtube.com/watch?v=...',
                        prefixIcon: Icon(Icons.link),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'YouTube URL is required';
                        }
                        if (!value.contains('youtube.com') &&
                            !value.contains('youtu.be')) {
                          return 'Please enter a valid YouTube URL';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Paste your YouTube live stream URL here',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 16),

            // Class Details Section
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '📚 Class Details',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16),

                    // Subject dropdown
                    DropdownButtonFormField<String>(
                      initialValue: _subjects.contains(_subjectController.text)
                          ? _subjectController.text
                          : null,
                      decoration: InputDecoration(
                        labelText: 'Subject *',
                        prefixIcon: Icon(Icons.book),
                        border: OutlineInputBorder(),
                      ),
                      items: _subjects
                          .map(
                            (subject) => DropdownMenuItem(
                              value: subject,
                              child: Text(subject),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        _subjectController.text = value ?? '';
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please select a subject';
                        }
                        return null;
                      },
                    ),

                    SizedBox(height: 16),

                    // Topic
                    TextFormField(
                      controller: _topicController,
                      decoration: InputDecoration(
                        labelText: 'Topic/Title *',
                        hintText: 'Enter class topic',
                        prefixIcon: Icon(Icons.title),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Topic is required';
                        }
                        return null;
                      },
                    ),

                    SizedBox(height: 16),

                    // Description
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Description',
                        hintText: 'What will you cover in this class?',
                        prefixIcon: Icon(Icons.description),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 16),

            // Schedule & Settings Section
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '⏰ Schedule & Settings',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16),

                    // Start time
                    InkWell(
                      onTap: _selectStartTime,
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Start Time',
                          prefixIcon: Icon(Icons.schedule),
                          border: OutlineInputBorder(),
                        ),
                        child: Text(
                          DateFormat(
                            'MMM dd, yyyy - hh:mm a',
                          ).format(_selectedStartTime),
                        ),
                      ),
                    ),

                    SizedBox(height: 16),

                    // Duration
                    TextFormField(
                      controller: _durationController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Duration (minutes)',
                        prefixIcon: Icon(Icons.timer),
                        border: OutlineInputBorder(),
                        suffixText: 'min',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Duration is required';
                        }
                        final duration = int.tryParse(value);
                        if (duration == null || duration <= 0) {
                          return 'Please enter a valid duration';
                        }
                        return null;
                      },
                    ),

                    SizedBox(height: 16),

                    // Difficulty
                    DropdownButtonFormField<String>(
                      initialValue: _selectedDifficulty,
                      decoration: InputDecoration(
                        labelText: 'Difficulty Level',
                        prefixIcon: Icon(Icons.school),
                        border: OutlineInputBorder(),
                      ),
                      items: _difficulties
                          .map(
                            (difficulty) => DropdownMenuItem(
                              value: difficulty,
                              child: Text(difficulty.toUpperCase()),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedDifficulty = value!;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 16),

            // Subscription & Access Section
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🔐 Access Control',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16),

                    // Requires subscription toggle
                    SwitchListTile(
                      title: Text('Requires Subscription'),
                      subtitle: Text('Students need paid subscription to join'),
                      value: _requiresSubscription,
                      onChanged: (value) {
                        setState(() {
                          _requiresSubscription = value;
                        });
                      },
                    ),

                    if (_requiresSubscription) ...[
                      SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedSubscriptionType,
                        decoration: InputDecoration(
                          labelText: 'Required Subscription',
                          prefixIcon: Icon(Icons.star),
                          border: OutlineInputBorder(),
                        ),
                        items: _subscriptionTypes
                            .map(
                              (type) => DropdownMenuItem(
                                value: type,
                                child: Row(
                                  children: [
                                    Icon(
                                      type == 'free'
                                          ? Icons.circle
                                          : type == 'basic'
                                          ? Icons.star
                                          : Icons.star_border,
                                      color: type == 'free'
                                          ? Colors.grey
                                          : type == 'basic'
                                          ? Colors.blue
                                          : Colors.purple,
                                    ),
                                    SizedBox(width: 8),
                                    Text(type.toUpperCase()),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedSubscriptionType = value!;
                          });
                        },
                      ),
                    ],

                    SizedBox(height: 16),

                    // Active toggle
                    SwitchListTile(
                      title: Text('Active'),
                      subtitle: Text('Make class visible to students'),
                      value: _isActive,
                      onChanged: (value) {
                        setState(() {
                          _isActive = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 16),

            // Tags Section
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🏷️ Tags',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _tagController,
                            decoration: InputDecoration(
                              labelText: 'Add Tag',
                              hintText: 'e.g., calculus, exam, revision',
                              border: OutlineInputBorder(),
                            ),
                            onFieldSubmitted: (_) => _addTag(),
                          ),
                        ),
                        SizedBox(width: 8),
                        ElevatedButton(onPressed: _addTag, child: Text('Add')),
                      ],
                    ),

                    if (_tags.isNotEmpty) ...[
                      SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _tags
                            .map(
                              (tag) => Chip(
                                label: Text(tag),
                                deleteIcon: Icon(Icons.close, size: 18),
                                onDeleted: () => _removeTag(tag),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            SizedBox(height: 32),

            // Create button
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _isCreating ? null : _createLiveClass,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isCreating
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          ),
                          SizedBox(width: 12),
                          Text('Creating Live Class...'),
                        ],
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.live_tv),
                          SizedBox(width: 8),
                          Text(
                            'CREATE LIVE CLASS',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
              ),
            ),

            SizedBox(height: 16),

            // Help text
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info, color: Colors.blue),
                      SizedBox(width: 8),
                      Text(
                        'Quick Tips',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue[700],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    '• Start your YouTube live stream before the scheduled time\n'
                    '• Set your YouTube stream to "Public" or "Unlisted"\n'
                    '• Students will be notified when the class starts\n'
                    '• You can edit class details anytime before it starts',
                    style: TextStyle(color: Colors.blue[700]),
                  ),
                ],
              ),
            ),

            SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
