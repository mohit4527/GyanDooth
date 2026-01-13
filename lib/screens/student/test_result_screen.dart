import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/test_result_provider.dart';
import '../../models/test_result_model.dart';
import '../../services/session_manager.dart';

class TestResultScreen extends ConsumerStatefulWidget {
  const TestResultScreen({super.key});

  @override
  ConsumerState<TestResultScreen> createState() => _TestResultScreenState();
}

class _TestResultScreenState extends ConsumerState<TestResultScreen> {
  String? studentId;

  @override
  void initState() {
    super.initState();
    _fetchResults();
  }

  Future<void> _fetchResults() async {
    studentId = await SessionManager.getUserId();
    if (studentId != null) {
      await ref.read(testResultProvider.notifier).fetchResults(studentId!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(testResultProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Test Results')),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.error != null
          ? Center(
              child: Text(
                state.error!,
                style: const TextStyle(color: Colors.red),
              ),
            )
          : state.results.isEmpty
          ? const Center(child: Text('No results found.'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.results.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final result = state.results[index];
                return _resultCard(result);
              },
            ),
    );
  }

  Widget _resultCard(TestResult result) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              result.title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(
              'Subject: ${result.subject}',
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            Text(
              'Date: ${result.date.toLocal().toString().split(' ')[0]}',
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            Text(
              'Duration: ${result.duration} min',
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            if (result.submittedAt != null)
              Text(
                'Submitted: ${result.submittedAt!.toLocal().toString().split(".")[0]}',
                style: const TextStyle(fontSize: 13, color: Colors.blue),
              ),
            if (result.marks != null)
              Text(
                'Marks: ${result.marks}',
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            if (result.feedback != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Feedback: ${result.feedback}',
                  style: const TextStyle(fontSize: 13, color: Colors.orange),
                ),
              ),
            if (result.answerFiles.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 8,
                  children: result.answerFiles
                      .map((file) => Chip(label: Text(file.fileType)))
                      .toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
