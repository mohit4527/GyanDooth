import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../providers/student_class_provider.dart';
import '../../theme/app_theme.dart';

class StudentScheduledClassesScreen extends ConsumerWidget {
  const StudentScheduledClassesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(studentClassProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Scheduled Classes'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      backgroundColor: AppColors.backgroundPrimary,
      body: RefreshIndicator(
        onRefresh: () async =>
            ref.read(studentClassProvider.notifier).fetchClasses(),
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
                padding: const EdgeInsets.all(16),
                itemCount: state.classes.length,
                separatorBuilder: (_, __) => const SizedBox(height: 18),
                itemBuilder: (context, idx) {
                  final c = state.classes[idx];
                  final startDate = DateFormat(
                    'EEE, MMM d',
                  ).format(c.startTime);
                  final startTime = DateFormat('hh:mm a').format(c.startTime);
                  return Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      /*gradient: LinearGradient(
                                colors: [AppColors.primary.withOpacity(0.08), Colors.white],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),*/
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Card(
                      color: Colors.transparent,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header with subject and teacher
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(20),
                              ),
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.primary,
                                  AppColors.primary.withOpacity(0.7),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.class_,
                                  color: Colors.white,
                                  size: 28,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    c.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                      color: Colors.white,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Chip(
                                  backgroundColor: Colors.white,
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
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.book,
                                      color: AppColors.primary,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Subject: ',
                                      style: TextStyle(
                                        color: Colors.blueGrey.shade700,
                                      ),
                                    ),
                                    Text(
                                      c.subject,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.person,
                                      color: AppColors.primary,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Teacher: ',
                                      style: TextStyle(
                                        color: Colors.blueGrey.shade700,
                                      ),
                                    ),
                                    Text(
                                      c.teacher.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_today,
                                      color: AppColors.primary,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Date: ',
                                      style: TextStyle(
                                        color: Colors.blueGrey.shade700,
                                      ),
                                    ),
                                    Text(
                                      startDate,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.timer,
                                      color: AppColors.primary,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Duration: ',
                                      style: TextStyle(
                                        color: Colors.blueGrey.shade700,
                                      ),
                                    ),
                                    Text(
                                      '${c.duration} min',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                if (c.description.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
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
                                    padding: const EdgeInsets.only(top: 10),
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
                                      style: TextButton.styleFrom(
                                        backgroundColor: AppColors.primary
                                            .withOpacity(0.08),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      onPressed: () =>
                                          _launchUrl(context, c.liveLink),
                                    ),
                                  ),
                                if (c.attachments.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 10),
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
                                              style: OutlinedButton.styleFrom(
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                              ),
                                              onPressed: () => _openAttachment(
                                                context,
                                                a.fileUrl,
                                              ),
                                            ),
                                          )
                                          .toList(),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => ref.read(studentClassProvider.notifier).fetchClasses(),
        child: const Icon(Icons.refresh),
      ),
    );
  }

  void _launchUrl(BuildContext context, String url) async {
    // TODO: Implement url_launcher logic
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Open live link')));
  }

  void _openAttachment(BuildContext context, String url) {
    // TODO: Implement file/pdf viewer logic
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Open attachment')));
  }
}
