import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/test_submit_provider.dart';

class TestAttemptScreen extends StatefulWidget {
  final String pdfUrl;
  final int durationMinutes;
  final String testId;
  final String studentId;

  const TestAttemptScreen({
    super.key,
    required this.pdfUrl,
    required this.durationMinutes,
    required this.testId,
    required this.studentId,
  });

  @override
  State<TestAttemptScreen> createState() => _TestAttemptScreenState();
}

class _TestAttemptScreenState extends State<TestAttemptScreen> {
  late Timer _timer;
  int _remainingSeconds = 0;
  bool _showExitDialog = false;
  String? _selectedFilePath;
  String? _localPdfPath;
  bool _isLoadingPdf = true;
  String? _pdfError;
  bool _showSubmitDialog = false;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.durationMinutes * 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() {
          _remainingSeconds--;
        });
      } else {
        _timer.cancel();
        // Optionally: auto-submit or exit
      }
    });
    _downloadPdf();
  }

  Future<void> _downloadPdf() async {
    setState(() {
      _isLoadingPdf = true;
      _pdfError = null;
    });
    try {
      final response = await http.get(Uri.parse(widget.pdfUrl));
      if (response.statusCode == 200) {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/test_attempt.pdf');
        await file.writeAsBytes(response.bodyBytes);
        setState(() {
          _localPdfPath = file.path;
          _isLoadingPdf = false;
        });
      } else {
        setState(() {
          _pdfError = 'Failed to load PDF (${response.statusCode})';
          _isLoadingPdf = false;
        });
      }
    } catch (e) {
      setState(() {
        _pdfError = 'Error loading PDF: $e';
        _isLoadingPdf = false;
      });
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String _formatTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result != null && result.files.single.path != null) {
      setState(() {
        _selectedFilePath = result.files.single.path;
      });
    }
  }

  Future<bool> _onWillPop() async {
    setState(() {
      _showExitDialog = true;
    });
    return false;
  }

  void _closeExitDialog() {
    setState(() {
      _showExitDialog = false;
    });
  }

  void _submitAnswerSheet(BuildContext context, WidgetRef ref) async {
    if (_selectedFilePath == null) return;
    setState(() {
      _showSubmitDialog = true;
    });
    await ref
        .read(testSubmitProvider.notifier)
        .submitTest(
          testId: widget.testId,
          studentId: widget.studentId,
          answerFilePath: _selectedFilePath!,
        );
    setState(() {
      _showSubmitDialog = false;
    });
    final state = ref.read(testSubmitProvider);
    if (state.success) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Success'),
            content: Text(state.message ?? 'Test submitted successfully!'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } else if (state.error != null) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Error'),
            content: Text(state.error!),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        final submitState = ref.watch(testSubmitProvider);
        return WillPopScope(
          onWillPop: _onWillPop,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Test Attempt'),
              actions: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Center(
                    child: Text(
                      _formatTime(_remainingSeconds),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            body: Stack(
              children: [
                Column(
                  children: [
                    Expanded(
                      child: _isLoadingPdf
                          ? const Center(child: CircularProgressIndicator())
                          : _pdfError != null
                          ? Center(
                              child: Text(
                                _pdfError!,
                                style: const TextStyle(color: Colors.red),
                              ),
                            )
                          : _localPdfPath != null
                          ? PDFView(filePath: _localPdfPath!)
                          : const Center(child: Text('No PDF available.')),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          ElevatedButton.icon(
                            icon: const Icon(Icons.upload_file),
                            label: Text(
                              _selectedFilePath == null
                                  ? 'Upload Answer Sheet'
                                  : 'File Selected',
                            ),
                            onPressed: _pickFile,
                          ),
                          if (_selectedFilePath != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(_selectedFilePath!),
                            ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed:
                                submitState.isLoading ||
                                    _selectedFilePath == null
                                ? null
                                : () => _submitAnswerSheet(context, ref),
                            child: submitState.isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Submit Answer Sheet'),
                          ),
                          if (submitState.success)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                submitState.message ??
                                    'Test submitted successfully!',
                                style: const TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          if (submitState.error != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                submitState.error!,
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (_showExitDialog)
                  AlertDialog(
                    title: const Text('Exit Test'),
                    content: const Text(
                      'Are you sure you want to exit the test?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: _closeExitDialog,
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        child: const Text('Exit'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
