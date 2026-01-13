// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:gyan_dooth/SuperBoard/core/enums.dart';
// import 'package:gyan_dooth/SuperBoard/feature/superboard/presentation/pages/agora_session_page.dart';
// import '../../models/student_live_classes_model.dart';
// import '../../providers/student_live_classes_provider.dart';
// import '../../widgets/TutionLiveBatchCard.dart';
// import '../../services/debug_helper.dart';
// import '../../services/session_manager.dart';
// import 'package:intl/intl.dart';

// class ClassBatchScreen extends ConsumerStatefulWidget {
//   const ClassBatchScreen({super.key});

//   @override
//   ConsumerState<ClassBatchScreen> createState() =>
//       _LiveTuitionBatchesScreenState();
// }

// class _LiveTuitionBatchesScreenState extends ConsumerState<ClassBatchScreen>
//     with WidgetsBindingObserver {
//   String selectedClass = "All";
//   String selectedMedium = "All";

//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addObserver(this);

//     // Fetch student live classes when screen loads
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       print('🚀 ClassBatchScreen: Starting initial data fetch...');
//       _printDebugInfo();

//       // Force fresh fetch on screen load
//       ref.read(studentLiveClassesProvider.notifier).forceFreshFetch().then((_) {
//         final state = ref.read(studentLiveClassesProvider);
//         print(
//           '✅ Initial fetch complete: ${state.liveClassesResponse?.liveClasses.length ?? 0} classes loaded',
//         );
//         if (state.error != null) {
//           print('❌ Initial fetch error: ${state.error}');
//         }
//       });
//     });

//     // Set up periodic refresh every 30 seconds for live updates
//     _setupPeriodicRefresh();
//   }

//   void _setupPeriodicRefresh() {
//     Future.delayed(const Duration(seconds: 15), () async {
//       // Reduced to 15 seconds for faster updates
//       if (mounted) {
//         // Check if user is in video session - if yes, skip refresh
//         final isInVideoSession = await SessionManager.isInVideoSession();
//         if (isInVideoSession) {
//           print('🎥 Skipping auto-refresh - user is in video session');
//           _setupPeriodicRefresh(); // Schedule next check
//           return;
//         }

//         print('🔄 Auto-refreshing student live classes...');
//         final currentState = ref.read(studentLiveClassesProvider);
//         final previousCount =
//             currentState.liveClassesResponse?.liveClasses.length ?? 0;

//         ref
//             .read(studentLiveClassesProvider.notifier)
//             .fetchStudentLiveClasses()
//             .then((_) {
//               if (mounted) {
//                 final newState = ref.read(studentLiveClassesProvider);
//                 final newCount =
//                     newState.liveClassesResponse?.liveClasses.length ?? 0;

//                 if (newCount != previousCount) {
//                   print('🎯 Class count changed: $previousCount → $newCount');
//                   ScaffoldMessenger.of(context).showSnackBar(
//                     SnackBar(
//                       content: Text(
//                         '📚 Live classes updated! Found $newCount classes',
//                       ),
//                       backgroundColor: Colors.green,
//                       duration: const Duration(seconds: 2),
//                     ),
//                   );
//                 }
//               }
//             });

//         _setupPeriodicRefresh(); // Schedule next refresh
//       }
//     });
//   }

//   @override
//   void didChangeAppLifecycleState(AppLifecycleState state) {
//     super.didChangeAppLifecycleState(state);
//     // Refresh when app comes to foreground
//     if (state == AppLifecycleState.resumed) {
//       print('📱 App resumed - refreshing live classes');
//       ref.read(studentLiveClassesProvider.notifier).fetchStudentLiveClasses();
//     }
//   }

//   @override
//   void dispose() {
//     WidgetsBinding.instance.removeObserver(this);
//     super.dispose();
//   }

//   Future<void> _printDebugInfo() async {
//     print('=== Student Live Classes Debug ===');
//     print('Screen: ClassBatchScreen initialized');
//     print('Auto-refresh: Every 15 seconds');
//     print('Cache-busting: Enabled');

//     // Print session info
//     try {
//       final token = await SessionManager.getUserToken();
//       final studentId = await SessionManager.getUserId();
//       print('🔐 Token exists: ${token != null && token.isNotEmpty}');
//       print('👤 Student ID: $studentId');

//       if (token != null && token.length > 20) {
//         print('🔐 Token preview: ${token.substring(0, 20)}...');
//       }
//     } catch (e) {
//       print('❌ Session info error: $e');
//     }

//     print('===============================');
//     await DebugHelper.printDebugReport();
//   }

//   List<StudentLiveClass> getFilteredClasses(List<StudentLiveClass> allClasses) {
//     return allClasses.where((liveClass) {
//       final matchesClass =
//           selectedClass == "All" ||
//           (liveClass.classLevel.isNotEmpty &&
//               (liveClass.classLevel.toLowerCase().contains(
//                     selectedClass.toLowerCase(),
//                   ) ||
//                   liveClass.classLevel == selectedClass));
//       final matchesMedium =
//           selectedMedium == "All" ||
//           (liveClass.medium.isNotEmpty &&
//               liveClass.medium.toLowerCase().contains(
//                 selectedMedium.toLowerCase(),
//               ));
//       return matchesClass && matchesMedium;
//     }).toList();
//   }

//   String formatDateTime(DateTime dateTime) {
//     return DateFormat('MMM dd, yyyy • hh:mm a').format(dateTime);
//   }

//   String formatTime(DateTime dateTime) {
//     return DateFormat('hh:mm a').format(dateTime);
//   }

//   @override
//   Widget build(BuildContext context) {
//     final liveClassesState = ref.watch(studentLiveClassesProvider);

//     return Scaffold(
//       backgroundColor: Colors.grey.shade50,
//       appBar: AppBar(
//         title: const Text(
//           "Tuition Batches",
//           style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
//         ),
//         backgroundColor: Colors.red,
//         elevation: 0,
//         actions: [
//           // TEST API: Check what's happening with student API
//           IconButton(
//             icon: const Icon(Icons.api, color: Colors.white),
//             onPressed: () async {
//               print('🔍 TESTING STUDENT API...');
//               try {
//                 final token = await SessionManager.getUserToken();
//                 final studentId = await SessionManager.getUserId();

//                 print('Token exists: ${token != null}');
//                 print('Student ID: $studentId');

//                 // Force refresh and see what happens
//                 await ref
//                     .read(studentLiveClassesProvider.notifier)
//                     .forceFreshFetch();

//                 final state = ref.read(studentLiveClassesProvider);
//                 print(
//                   'Classes loaded: ${state.liveClassesResponse?.liveClasses.length ?? 0}',
//                 );
//                 print('Has error: ${state.error != null}');
//                 print('Error: ${state.error}');

//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(
//                     content: Text(
//                       'API Test: ${state.liveClassesResponse?.liveClasses.length ?? 0} classes, Error: ${state.error ?? "None"}',
//                     ),
//                     backgroundColor: state.error != null
//                         ? Colors.red
//                         : Colors.green,
//                     duration: Duration(seconds: 4),
//                   ),
//                 );
//               } catch (e) {
//                 print('API Test error: $e');
//               }
//             },
//           ),
//           // QUICK TEST: Direct join teacher session
//           IconButton(
//             icon: const Icon(Icons.video_call, color: Colors.white),
//             onPressed: () {
//               print('🎓 STUDENT FORCE JOIN: LIVE4547');
//               Navigator.pushReplacement(
//                 // Use pushReplacement to prevent stacking
//                 context,
//                 MaterialPageRoute(
//                   builder: (context) => MainSessionPage(
//                     role: UserRole.student,
//                     joinRoomId: 'LIVE4547',
//                   ),
//                 ),
//               );
//             },
//           ),
//           IconButton(
//             icon: const Icon(Icons.bug_report, color: Colors.white),
//             onPressed: () async {
//               final state = ref.read(studentLiveClassesProvider);

//               // Get session info for debug
//               String debugInfo =
//                   'Loading: ${state.isLoading}\n'
//                   'Error: ${state.error ?? 'None'}\n'
//                   'Classes: ${state.liveClassesResponse?.liveClasses.length ?? 0}\n'
//                   'Success: ${state.liveClassesResponse?.success ?? false}\n';

//               try {
//                 final token = await SessionManager.getUserToken();
//                 final studentId = await SessionManager.getUserId();
//                 debugInfo += '\n--- Session Info ---\n';
//                 debugInfo +=
//                     'Token exists: ${token != null && token.isNotEmpty}\n';
//                 debugInfo += 'Student ID: ${studentId ?? 'Not found'}\n';
//                 if (token != null && token.length > 20) {
//                   debugInfo += 'Token preview: ${token.substring(0, 20)}...\n';
//                 }
//               } catch (e) {
//                 debugInfo += '\nSession error: $e\n';
//               }

//               debugInfo += '\n--- Classes ---\n';
//               debugInfo +=
//                   state.liveClassesResponse?.liveClasses
//                       .map((c) => '- ${c.topic} (${c.classLevel})')
//                       .join('\n') ??
//                   'None';

//               showDialog(
//                 context: context,
//                 builder: (context) => AlertDialog(
//                   title: const Text('🔍 Debug Info'),
//                   content: SingleChildScrollView(
//                     child: SelectableText(debugInfo),
//                   ),
//                   actions: [
//                     TextButton(
//                       onPressed: () {
//                         print('📋 Debug info copied to console:');
//                         print(debugInfo);
//                       },
//                       child: const Text('Print to Console'),
//                     ),
//                     TextButton(
//                       onPressed: () => Navigator.pop(context),
//                       child: const Text('Close'),
//                     ),
//                   ],
//                 ),
//               );
//             },
//           ),
//           IconButton(
//             icon: const Icon(Icons.refresh, color: Colors.white),
//             onPressed: () {
//               print('🔄 Manual refresh triggered - Force fetch');
//               final currentState = ref.read(studentLiveClassesProvider);
//               final previousCount =
//                   currentState.liveClassesResponse?.liveClasses.length ?? 0;

//               ref.read(studentLiveClassesProvider.notifier).forceFreshFetch().then((
//                 _,
//               ) {
//                 final newState = ref.read(studentLiveClassesProvider);
//                 final newCount =
//                     newState.liveClassesResponse?.liveClasses.length ?? 0;

//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(
//                     content: Text(
//                       newCount != previousCount
//                           ? '✅ Updated! Found $newCount classes (was $previousCount)'
//                           : '� Refreshed! Still showing $newCount classes',
//                     ),
//                     backgroundColor: newCount != previousCount
//                         ? Colors.green
//                         : Colors.blue,
//                     duration: const Duration(seconds: 3),
//                   ),
//                 );
//               });
//             },
//           ),
//         ],
//       ),
//       body: Column(
//         children: [
//           const SizedBox(height: 10),
//           // Filters
//           Container(
//             margin: const EdgeInsets.symmetric(horizontal: 16),
//             padding: const EdgeInsets.all(16),
//             decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: BorderRadius.circular(12),
//               boxShadow: [
//                 BoxShadow(
//                   color: Colors.grey.withOpacity(0.1),
//                   spreadRadius: 1,
//                   blurRadius: 4,
//                   offset: const Offset(0, 2),
//                 ),
//               ],
//             ),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 const Text(
//                   "Filter Classes",
//                   style: TextStyle(
//                     fontSize: 16,
//                     fontWeight: FontWeight.bold,
//                     color: Colors.grey,
//                   ),
//                 ),
//                 const SizedBox(height: 12),
//                 Row(
//                   children: [
//                     // Class Dropdown
//                     Expanded(
//                       child: DropdownButtonFormField<String>(
//                         initialValue: selectedClass,
//                         decoration: InputDecoration(
//                           labelText: "Class",
//                           border: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(8),
//                           ),
//                           contentPadding: const EdgeInsets.symmetric(
//                             horizontal: 12,
//                             vertical: 8,
//                           ),
//                         ),
//                         items:
//                             [
//                                   "All",
//                                   "Class 9",
//                                   "Class 10",
//                                   "Class 11",
//                                   "Class 12",
//                                   "10",
//                                   "11",
//                                   "12",
//                                 ]
//                                 .map(
//                                   (value) => DropdownMenuItem(
//                                     value: value,
//                                     child: Text(value),
//                                   ),
//                                 )
//                                 .toList(),
//                         onChanged: (value) {
//                           setState(() {
//                             selectedClass = value!;
//                           });
//                         },
//                       ),
//                     ),
//                     const SizedBox(width: 12),
//                     // Medium Dropdown
//                     Expanded(
//                       child: DropdownButtonFormField<String>(
//                         initialValue: selectedMedium,
//                         decoration: InputDecoration(
//                           labelText: "Medium",
//                           border: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(8),
//                           ),
//                           contentPadding: const EdgeInsets.symmetric(
//                             horizontal: 12,
//                             vertical: 8,
//                           ),
//                         ),
//                         items: ["All", "English", "Assamese", "Hindi"]
//                             .map(
//                               (value) => DropdownMenuItem(
//                                 value: value,
//                                 child: Text(value),
//                               ),
//                             )
//                             .toList(),
//                         onChanged: (value) {
//                           setState(() {
//                             selectedMedium = value!;
//                           });
//                         },
//                       ),
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           ),

//           const SizedBox(height: 16),

//           // Content based on state
//           Expanded(
//             child: liveClassesState.isLoading
//                 ? Center(
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         const CircularProgressIndicator(color: Colors.red),
//                         const SizedBox(height: 16),
//                         const Text(
//                           "Loading live classes...",
//                           style: TextStyle(fontSize: 16, color: Colors.grey),
//                         ),
//                         const SizedBox(height: 8),
//                         Text(
//                           "Fetching fresh data from server...",
//                           style: TextStyle(
//                             fontSize: 12,
//                             color: Colors.grey.shade500,
//                           ),
//                         ),
//                       ],
//                     ),
//                   )
//                 : liveClassesState.error != null
//                 ? Center(
//                     child: Container(
//                       margin: const EdgeInsets.all(16),
//                       padding: const EdgeInsets.all(20),
//                       decoration: BoxDecoration(
//                         color: Colors.red.shade50,
//                         borderRadius: BorderRadius.circular(12),
//                         border: Border.all(color: Colors.red.shade200),
//                       ),
//                       child: Column(
//                         mainAxisSize: MainAxisSize.min,
//                         children: [
//                           Icon(
//                             Icons.error_outline,
//                             color: Colors.red,
//                             size: 64,
//                           ),
//                           const SizedBox(height: 16),
//                           Text(
//                             "Unable to Load Classes",
//                             style: TextStyle(
//                               fontSize: 20,
//                               fontWeight: FontWeight.bold,
//                               color: Colors.grey.shade800,
//                             ),
//                           ),
//                           const SizedBox(height: 8),
//                           Text(
//                             liveClassesState.error!,
//                             style: TextStyle(
//                               fontSize: 14,
//                               color: Colors.red.shade600,
//                             ),
//                             textAlign: TextAlign.center,
//                           ),
//                           const SizedBox(height: 20),
//                           Row(
//                             mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                             children: [
//                               ElevatedButton.icon(
//                                 onPressed: () {
//                                   ref
//                                       .read(studentLiveClassesProvider.notifier)
//                                       .clearError();
//                                   ref
//                                       .read(studentLiveClassesProvider.notifier)
//                                       .forceFreshFetch(); // Use force fetch for fresh data
//                                 },
//                                 icon: const Icon(Icons.refresh),
//                                 label: const Text("Force Refresh"),
//                                 style: ElevatedButton.styleFrom(
//                                   backgroundColor: Colors.green,
//                                   foregroundColor: Colors.white,
//                                 ),
//                               ),
//                               OutlinedButton.icon(
//                                 onPressed: () {
//                                   ref
//                                       .read(studentLiveClassesProvider.notifier)
//                                       .clearError();
//                                 },
//                                 icon: const Icon(Icons.close),
//                                 label: const Text("Dismiss"),
//                               ),
//                             ],
//                           ),
//                         ],
//                       ),
//                     ),
//                   )
//                 : liveClassesState.liveClassesResponse?.liveClasses.isEmpty ==
//                       true
//                 ? Center(
//                     child: Container(
//                       margin: const EdgeInsets.all(16),
//                       padding: const EdgeInsets.all(20),
//                       child: Column(
//                         mainAxisSize: MainAxisSize.min,
//                         children: [
//                           Icon(
//                             Icons.video_call_outlined,
//                             color: Colors.grey.shade400,
//                             size: 64,
//                           ),
//                           const SizedBox(height: 16),
//                           Text(
//                             "No Live Classes Available",
//                             style: TextStyle(
//                               fontSize: 18,
//                               fontWeight: FontWeight.bold,
//                               color: Colors.grey.shade600,
//                             ),
//                           ),
//                           const SizedBox(height: 8),
//                           Text(
//                             "There are no live classes scheduled at the moment.",
//                             style: TextStyle(
//                               fontSize: 14,
//                               color: Colors.grey.shade500,
//                             ),
//                             textAlign: TextAlign.center,
//                           ),
//                         ],
//                       ),
//                     ),
//                   )
//                 : () {
//                     final allClasses =
//                         liveClassesState.liveClassesResponse?.liveClasses ?? [];
//                     final filteredClasses = getFilteredClasses(allClasses);
//                     final totalItems = filteredClasses.length;

//                     if (totalItems == 0) {
//                       return Center(
//                         child: Container(
//                           margin: const EdgeInsets.all(16),
//                           padding: const EdgeInsets.all(20),
//                           child: Column(
//                             mainAxisSize: MainAxisSize.min,
//                             children: [
//                               Icon(
//                                 Icons.filter_list_off,
//                                 color: Colors.grey.shade400,
//                                 size: 64,
//                               ),
//                               const SizedBox(height: 16),
//                               Text(
//                                 "No Classes Found",
//                                 style: TextStyle(
//                                   fontSize: 18,
//                                   fontWeight: FontWeight.bold,
//                                   color: Colors.grey.shade600,
//                                 ),
//                               ),
//                               const SizedBox(height: 8),
//                               Text(
//                                 "No classes match your selected filters. Try adjusting your search criteria.",
//                                 style: TextStyle(
//                                   fontSize: 14,
//                                   color: Colors.grey.shade500,
//                                 ),
//                                 textAlign: TextAlign.center,
//                               ),
//                             ],
//                           ),
//                         ),
//                       );
//                     }

//                     return ListView.builder(
//                       padding: const EdgeInsets.symmetric(horizontal: 16),
//                       itemCount: filteredClasses.length,
//                       itemBuilder: (context, index) {
//                         final liveClass = filteredClasses[index];
//                         return Container(
//                           margin: const EdgeInsets.only(bottom: 12),
//                           decoration: BoxDecoration(
//                             color: Colors.white,
//                             borderRadius: BorderRadius.circular(12),
//                             boxShadow: [
//                               BoxShadow(
//                                 color: Colors.grey.withOpacity(0.1),
//                                 spreadRadius: 1,
//                                 blurRadius: 4,
//                                 offset: const Offset(0, 2),
//                               ),
//                             ],
//                           ),
//                           child: TuitionBatchCard(
//                             title: liveClass.topic,
//                             className: liveClass.classLevel,
//                             medium: liveClass.medium,
//                             seats: liveClass.seats ?? 0,
//                             mentors: ["${liveClass.userId.name} • Teacher"],
//                             startTime: formatTime(liveClass.startTime),
//                             endTime: formatTime(liveClass.endTime),
//                             joinedCount: liveClass.joinedCount,
//                             isLive:
//                                 DateTime.now().isAfter(liveClass.startTime) &&
//                                 DateTime.now().isBefore(liveClass.endTime),
//                             onTap: () {
//                               if (liveClass.liveStreamId.isNotEmpty) {
//                                 print(
//                                   '🎓 STUDENT JOINING SESSION: ${liveClass.liveStreamId}',
//                                 );
//                                 print('🎓 Class Topic: ${liveClass.topic}');

//                                 // Navigate to live class screen with liveStreamId
//                                 Navigator.push(
//                                   context,
//                                   MaterialPageRoute(
//                                     builder: (context) => MainSessionPage(
//                                       role: UserRole.student,
//                                       joinRoomId: liveClass.liveStreamId,
//                                     ),
//                                   ),
//                                 );
//                               } else {
//                                 ScaffoldMessenger.of(context).showSnackBar(
//                                   const SnackBar(
//                                     content: Text(
//                                       "Live stream ID is not available.",
//                                     ),
//                                     backgroundColor: Colors.red,
//                                   ),
//                                 );
//                                 return;
//                               }

//                               ScaffoldMessenger.of(context).showSnackBar(
//                                 SnackBar(
//                                   content: Text("Joining: ${liveClass.topic}"),
//                                   backgroundColor: Colors.green,
//                                 ),
//                               );

//                               // TODO: Implement join live class functionality
//                             },
//                           ),
//                         );
//                       },
//                     );
//                   }(),
//           ),
//         ],
//       ),
//     );
//   }
// }
