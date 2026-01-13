import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gyan_dooth/screens/student/test_attempt_screen.dart';
import 'package:gyan_dooth/screens/student/test_result_screen.dart';
import 'package:gyan_dooth/services/session_manager.dart';
import '../../models/student_test_model.dart';
import '../../providers/student_test_provider.dart';

class TestsScreen extends ConsumerStatefulWidget {
  const TestsScreen({super.key});

  @override
  ConsumerState<TestsScreen> createState() => _TestsScreenState();
}

class _TestsScreenState extends ConsumerState<TestsScreen> {
  final String studentId =
      '68b979b526e4c20f92cdb282'; // TODO: Replace with dynamic user id

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(studentTestProvider.notifier).fetchTests(studentId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(studentTestProvider);
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        title: Row(
          children: [
            const Icon(Icons.school, color: Colors.pink),
            const SizedBox(width: 8),
            const Text(
              "GyanDoot",
              style: TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            IconButton(
              onPressed: () {},
              icon: const Icon(Icons.search, color: Colors.black87),
            ),
            IconButton(
              onPressed: () {},
              icon: const Icon(Icons.notifications_none, color: Colors.black87),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              String? id = await SessionManager.getUserId();
              if (!context.mounted) return;
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TestResultScreen()),
              );
            },
            child: const Text(
              'Get Result',
              style: TextStyle(color: Colors.pink, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: state.isLoading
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
                itemCount: state.tests.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final test = state.tests[index];
                  return _testCard(test);
                },
              ),
      ),
    );
  }

  Widget _testCard(StudentTest test) {
    // Find the first PDF file (if any)
    TestFile? pdfFile;
    try {
      pdfFile = test.questionFiles.firstWhere(
        (file) => file.fileType == 'pdf' && file.fileUrl.isNotEmpty,
      );
    } catch (_) {
      pdfFile = test.questionFiles.isNotEmpty ? test.questionFiles.first : null;
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black12.withOpacity(0.05),
            blurRadius: 6,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        children: [
          // Test Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  test.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  test.subject,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 4),
                Text(
                  'Date: 	${test.date.toLocal().toString().split(' ')[0]}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                Text(
                  'Duration: ${test.duration} min',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                if (test.questionFiles.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Wrap(
                      spacing: 8,
                      children: test.questionFiles
                          .map((file) => Chip(label: Text(file.fileType)))
                          .toList(),
                    ),
                  ),
              ],
            ),
          ),
          // Start Button
          ElevatedButton(
            onPressed: pdfFile == null || pdfFile.fileUrl.isEmpty
                ? null
                : () async {
                    String? id = await SessionManager.getUserId();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TestAttemptScreen(
                          pdfUrl:
                              'http://tourpicker.sohail.codes${pdfFile!.fileUrl}',
                          durationMinutes: test.duration,
                          testId: test.id,
                          studentId: id ?? '68b979b526e4c20f92cdb282',
                        ),
                      ),
                    );
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              elevation: 0,
              side: const BorderSide(color: Colors.black12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            ),
            child: const Text("Start"),
          ),
        ],
      ),
    );
  }
}
