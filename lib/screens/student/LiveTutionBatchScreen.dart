import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/livestream_model.dart';
import '../../providers/livestream_provider.dart';
import '../../widgets/TutionLiveBatchCard.dart';
import 'youtube_livestream_webview.dart';
import 'package:intl/intl.dart';

class LiveTuitionBatchesScreen extends ConsumerStatefulWidget {
  const LiveTuitionBatchesScreen({super.key});

  @override
  ConsumerState<LiveTuitionBatchesScreen> createState() =>
      _LiveTuitionBatchesScreenState();
}

class _LiveTuitionBatchesScreenState
    extends ConsumerState<LiveTuitionBatchesScreen> {
  String selectedClass = "All";
  String selectedMedium = "All";

  @override
  void initState() {
    super.initState();
    // Fetch livestreams when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(livestreamProvider.notifier).fetchLivestreams();
    });
  }

  List<LivestreamModel> getFilteredClasses(List<LivestreamModel> allClasses) {
    return allClasses.where((liveClass) {
      final matchesClass =
          selectedClass == "All" ||
          (liveClass.classId != null &&
              liveClass.classId!.name.isNotEmpty &&
              (liveClass.classId!.name.toLowerCase().contains(
                    selectedClass.toLowerCase(),
                  ) ||
                  liveClass.classId!.name == selectedClass));
      final matchesMedium =
          selectedMedium == "All" ||
          (liveClass.medium.isNotEmpty &&
              liveClass.medium.toLowerCase().contains(
                selectedMedium.toLowerCase(),
              ));
      return matchesClass && matchesMedium;
    }).toList();
  }

  String formatDateTime(DateTime dateTime) {
    return DateFormat('MMM dd, yyyy • hh:mm a').format(dateTime);
  }

  String formatTime(DateTime dateTime) {
    return DateFormat('hh:mm a').format(dateTime);
  }

  @override
  Widget build(BuildContext context) {
    final livestreamState = ref.watch(livestreamProvider);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          "Tuition Batches",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.red,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () {
              ref.read(livestreamProvider.notifier).refreshLivestreams();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 10),
          // Filters
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Filter Classes",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    // Class Dropdown
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedClass,
                        decoration: InputDecoration(
                          labelText: "Class",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        items:
                            [
                                  "All",
                                  "Class 9",
                                  "Class 10",
                                  "Class 11",
                                  "Class 12",
                                  "10",
                                  "11",
                                  "12",
                                ]
                                .map(
                                  (value) => DropdownMenuItem(
                                    value: value,
                                    child: Text(value),
                                  ),
                                )
                                .toList(),
                        onChanged: (value) {
                          setState(() {
                            selectedClass = value!;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Medium Dropdown
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedMedium,
                        decoration: InputDecoration(
                          labelText: "Medium",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        items: ["All", "English", "Assamese", "Hindi"]
                            .map(
                              (value) => DropdownMenuItem(
                                value: value,
                                child: Text(value),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          setState(() {
                            selectedMedium = value!;
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Content based on state
          Expanded(
            child: livestreamState.isLoading
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(color: Colors.red),
                        SizedBox(height: 16),
                        Text(
                          "Loading live classes...",
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : livestreamState.error != null
                ? Center(
                    child: Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.error_outline,
                            color: Colors.red,
                            size: 48,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "Error loading live classes",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.red.shade700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            livestreamState.error!,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.red.shade600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              ref
                                  .read(livestreamProvider.notifier)
                                  .clearError();
                              ref
                                  .read(livestreamProvider.notifier)
                                  .fetchLivestreams();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text("Retry"),
                          ),
                        ],
                      ),
                    ),
                  )
                : livestreamState.livestreamResponse?.streams.isEmpty == true
                ? Center(
                    child: Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.video_call_outlined,
                            color: Colors.grey.shade400,
                            size: 64,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "No Live Classes Available",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "There are no live classes scheduled at the moment.",
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : () {
                    // Work directly with livestream models
                    final allStreams =
                        livestreamState.livestreamResponse?.streams ?? [];
                    final filteredClasses = getFilteredClasses(allStreams);

                    if (filteredClasses.isEmpty) {
                      return Center(
                        child: Container(
                          margin: const EdgeInsets.all(16),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.filter_list_off,
                                color: Colors.grey.shade400,
                                size: 64,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                "No Classes Found",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "No classes match your selected filters. Try adjusting your search criteria.",
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade500,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: filteredClasses.length,
                      itemBuilder: (context, index) {
                        final liveClass = filteredClasses[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.1),
                                spreadRadius: 1,
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: TuitionBatchCard(
                            title: liveClass.title,
                            className: liveClass.classId?.name ?? '',
                            medium: liveClass.medium,
                            seats: liveClass.accessibleStudents.length,
                            mentors: ["${liveClass.teacher.name} • Teacher"],
                            startTime: formatTime(liveClass.scheduledStartTime),
                            endTime: formatTime(liveClass.scheduledEndTime),
                            joinedCount: 0,
                            isLive: liveClass.isLive,
                            streamId: liveClass.id, // Pass the stream ID
                            onTap: () {
                              if (liveClass.youtubeEmbedUrl.isNotEmpty) {
                                // Navigate to YouTube WebView for live stream
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        YouTubeLiveStreamWebView(
                                          youtubeUrl: liveClass.youtubeEmbedUrl,
                                          title: liveClass.title,
                                        ),
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      "Live stream URL is not available.",
                                    ),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                                return;
                              }

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text("Opening: ${liveClass.title}"),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            },
                          ),
                        );
                      },
                    );
                  }(),
          ),
        ],
      ),
    );
  }
}
