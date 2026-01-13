import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/teacher_test_provider.dart';
import '../../models/teacher_test_model.dart';
import '../../services/session_manager.dart';
import '../../services/upload_result_service.dart';

class TeacherTestsScreen extends ConsumerStatefulWidget {
  const TeacherTestsScreen({super.key});

  @override
  ConsumerState<TeacherTestsScreen> createState() => _TeacherTestsScreenState();
}

class _TeacherTestsScreenState extends ConsumerState<TeacherTestsScreen> {
  String? token;

  @override
  void initState() {
    super.initState();
    _fetchTests();
  }

  Future<void> _fetchTests() async {
    token = await SessionManager.getUserToken();
    if (token != null) {
      await ref.read(teacherTestProvider.notifier).fetchTests(token!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(teacherTestProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('My Tests')),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.error != null
          ? Center(
              child: Text(
                state.error!,
                style: const TextStyle(color: Colors.red),
              ),
            )
          : state.tests.isEmpty
          ? const Center(child: Text('No tests found.'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.tests.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final test = state.tests[index];
                return _testCard(test);
              },
            ),
    );
  }

  Widget _testCard(TeacherTest test) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              test.title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(
              'Subject: ${test.subject}',
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            Text(
              'Date: ${test.date.toLocal().toString().split(' ')[0]}',
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            Text(
              'Duration: ${test.duration} min',
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            if (test.assignedTo.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(
                  spacing: 8,
                  children: test.assignedTo
                      .map((student) => Chip(label: Text(student.name)))
                      .toList(),
                ),
              ),
            if (test.questionFiles.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 8,
                  children: test.questionFiles
                      .map((file) => Chip(label: Text(file.fileType)))
                      .toList(),
                ),
              ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: test.submissions.isEmpty
                    ? null
                    : () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                TeacherTestSubmissionsScreen(test: test),
                          ),
                        );
                      },
                child: const Text('View Answers by Student'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TeacherTestSubmissionsScreen extends StatelessWidget {
  final TeacherTest test;
  const TeacherTestSubmissionsScreen({super.key, required this.test});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Submissions: ${test.title}')),
      body: test.submissions.isEmpty
          ? const Center(child: Text('No submissions yet.'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: test.submissions.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final sub = test.submissions[index];
                return Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Colors.pink.shade100,
                              foregroundColor: Colors.pink.shade900,
                              child: Text(
                                sub.student.name.isNotEmpty
                                    ? sub.student.name[0].toUpperCase()
                                    : '?',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    sub.student.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  if (sub.submittedAt != null)
                                    Text(
                                      'Submitted: ${sub.submittedAt!.toLocal().toString().split(".")[0]}',
                                      style: const TextStyle(
                                        color: Colors.blue,
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (sub.score != null)
                              Chip(
                                label: Text(
                                  'Score: ${sub.score}',
                                  style: const TextStyle(color: Colors.white),
                                ),
                                backgroundColor: Colors.green,
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (sub.remarks != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              'Remarks: ${sub.remarks}',
                              style: const TextStyle(
                                color: Colors.orange,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        if (sub.files.isNotEmpty)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Answer Files:',
                                style: TextStyle(fontWeight: FontWeight.w500),
                              ),
                              const SizedBox(height: 6),
                              ...sub.files.map(
                                (file) => ListTile(
                                  leading: Icon(
                                    Icons.picture_as_pdf,
                                    color: Colors.red.shade400,
                                  ),
                                  title: Text(file.fileType.toUpperCase()),
                                  subtitle: Text(file.fileUrl.split('/').last),
                                  trailing: ElevatedButton.icon(
                                    icon: const Icon(Icons.visibility),
                                    label: const Text('View'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.pink.shade100,
                                      foregroundColor: Colors.pink.shade900,
                                    ),
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => _StudentAnswerPdfScreen(
                                            pdfUrl:
                                                'http://tourpicker.sohail.codes${file.fileUrl}',
                                            studentName: sub.student.name,
                                            submissionId: test
                                                .submissions[index]
                                                .student
                                                .id,
                                            testId: test.id,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.upload_file),
                            label: const Text('Upload Result'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue.shade50,
                              foregroundColor: Colors.blue.shade900,
                            ),
                            onPressed: () {
                              // TODO: Implement upload result logic
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _StudentAnswerPdfScreen extends StatefulWidget {
  final String pdfUrl;
  final String studentName;
  final String submissionId;
  final String? testId;
  const _StudentAnswerPdfScreen({
    required this.pdfUrl,
    required this.studentName,
    required this.submissionId,
    required this.testId,
  });

  @override
  State<_StudentAnswerPdfScreen> createState() =>
      _StudentAnswerPdfScreenState();
}

class _StudentAnswerPdfScreenState extends State<_StudentAnswerPdfScreen> {
  String? _localPath;
  bool _isLoading = true;
  String? _error;
  bool _isPdf = false;

  @override
  void initState() {
    super.initState();
    _loadFile();
  }

  Future<void> _loadFile() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final ext = widget.pdfUrl.split('.').last.toLowerCase();
      _isPdf = ext == 'pdf';
      final response = await http.get(Uri.parse(widget.pdfUrl));
      if (response.statusCode == 200) {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/student_answer.${_isPdf ? 'pdf' : ext}');
        await file.writeAsBytes(response.bodyBytes);
        setState(() {
          _localPath = file.path;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = 'Failed to load file (${response.statusCode})';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error loading file: $e';
        _isLoading = false;
      });
    }
  }

  void _showGradeDialog(BuildContext context, String testId) {
    final marksController = TextEditingController();
    final feedbackController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Upload Result'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: marksController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Marks'),
              ),
              SizedBox(height: 15),
              TextField(
                controller: feedbackController,
                decoration: const InputDecoration(labelText: 'Feedback'),
                minLines: 1,
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final marks = int.tryParse(marksController.text.trim());
                final feedback = feedbackController.text.trim();
                if (marks == null || feedback.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter marks and feedback.'),
                    ),
                  );
                  return;
                }
                final token = await SessionManager.getUserToken();
                final studentId = widget.submissionId;
                final result = await uploadTestResult(
                  testId: testId.isNotEmpty ? testId : '',
                  token: token ?? '',
                  studentId: studentId,
                  marks: marks,
                  feedback: feedback,
                );
                if (result) {
                  if (mounted) {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Result uploaded successfully!'),
                      ),
                    );
                    Navigator.of(context).pop();
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Failed to upload result.')),
                  );
                }
              },
              child: const Text('Submit Result'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFileView() {
    if (_isPdf) {
      return _localPath != null
          ? PDFView(
              filePath: _localPath!,
              enableSwipe: true,
              swipeHorizontal: false,
              autoSpacing: true,
              pageFling: true,
              onError: (err) {
                setState(() {
                  _error = 'PDF error: $err';
                });
              },
              onPageError: (page, err) {
                setState(() {
                  _error = 'PDF page error: $err';
                });
              },
            )
          : const Center(child: Text('No PDF found.'));
    } else {
      // Try to show as image
      return _localPath != null
          ? Image.file(
              File(_localPath!),
              fit: BoxFit.contain,
              errorBuilder: (ctx, err, stack) =>
                  const Center(child: Text('Cannot display image.')),
            )
          : const Center(child: Text('No file found.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Answer - ${widget.studentName}')),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error, color: Colors.red, size: 48),
                    const SizedBox(height: 12),
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                      onPressed: _loadFile,
                    ),
                  ],
                ),
              )
            : _buildFileView(),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ElevatedButton.icon(
          icon: const Icon(Icons.upload_file),
          label: const Text('Upload Result'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue.shade50,
            foregroundColor: Colors.blue.shade900,
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: () => _showGradeDialog(context, widget.testId ?? ''),
        ),
      ),
    );
  }
}
