import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gyan_dooth/providers/locationprovider.dart';
import 'package:gyan_dooth/providers/tutionprovider.dart';
import 'package:gyan_dooth/screens/student/student_home_screen.dart';
import 'package:gyan_dooth/services/locationservice.dart';
import 'package:gyan_dooth/widgets/tutioncardwidget.dart';

import '../../providers/teachers_provider.dart';
import '../../theme/app_theme.dart';

class SuggestedTeacherScreen extends ConsumerStatefulWidget {
  final String teacherType;
  const SuggestedTeacherScreen({super.key, required this.teacherType});

  @override
  ConsumerState<SuggestedTeacherScreen> createState() =>
      _SuggestedTeacherScreenState();
}

class _SuggestedTeacherScreenState
    extends ConsumerState<SuggestedTeacherScreen> {
  @override
  void initState() {
    super.initState();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.teacherType == 'offline') {
        _initializeAndFetch();
      }
    });
  }

  // 🆕 Initialize location and fetch
  Future<void> _initializeAndFetch() async {
    // Try to get location first
    final locationState = ref.read(locationProvider);
    
    if (locationState.latitude == null) {
      // Location not yet obtained, try to get it
      await ref.read(locationProvider.notifier).getCurrentLocation();
    }
    
    // Now fetch teachers
    await _fetchOfflineTeachers();
  }

  Future<void> _fetchOfflineTeachers() async {
    // Get location from location provider
    final locationState = ref.read(locationProvider);
    final studentLat = locationState.latitude;
    final studentLng = locationState.longitude;

    print('📍 Fetching offline teachers with location: $studentLat, $studentLng');

    // Fetch tuitions with location filter
    if (studentLat != null && studentLng != null) {
      await ref.read(tuitionProvider.notifier).fetchTuitions(
            studentLat: studentLat,
            studentLng: studentLng,
            radius: 10.0,
          );
    } else {
      // Show dialog to enable location
      if (mounted) {
        _showEnableLocationDialog();
      }
      // Still fetch all tuitions (without distance filter)
      await ref.read(tuitionProvider.notifier).fetchTuitions();
    }
  }

  @override
  Widget build(BuildContext context) {
    final onlineTeachers = ref.watch(onlineTeachersProvider);
    final isLoadingTeachers = ref.watch(teachersLoadingProvider);
    final teachersError = ref.watch(teachersErrorProvider);

    // Watch tuition state for offline teachers
    final tuitionState = ref.watch(tuitionProvider);
    final tuitionList = tuitionState.tuitions;
    final isLoadingTuitions = tuitionState.isLoading;
    final tuitionsError = tuitionState.error;

    // 🆕 Watch location state
    final locationState = ref.watch(locationProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: Text(
          widget.teacherType == 'offline'
              ? locationState.latitude != null
                  ? "📍 Nearby Teachers (10km)"
                  : "📍 Teachers"
              : "🌐 Online Teachers",
          style: const TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          // 🆕 Location status indicator for offline teachers
          if (widget.teacherType == 'offline')
            IconButton(
              icon: Icon(
                locationState.latitude != null
                    ? Icons.location_on
                    : Icons.location_off,
                color: locationState.latitude != null
                    ? Colors.greenAccent
                    : Colors.white70,
              ),
              onPressed: _showLocationDialog,
              tooltip: locationState.latitude != null
                  ? 'Location enabled'
                  : 'Enable location',
            ),
          if (widget.teacherType == 'offline')
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              onPressed: _fetchOfflineTeachers,
              tooltip: 'Refresh',
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          if (widget.teacherType == 'offline') {
            await _fetchOfflineTeachers();
          } else {
            await ref.read(teachersProvider.notifier).fetchOnlineTeachers();
          }
        },
        child: widget.teacherType == "online"
            ? _buildOnlineTeachers(
                onlineTeachers, isLoadingTeachers, teachersError)
            : _buildOfflineTeachers(
                tuitionList,
                isLoadingTuitions,
                tuitionsError,
                locationState, // 🆕 Pass location state
              ),
      ),
    );
  }

  // Build Online Teachers List
  Widget _buildOnlineTeachers(
    List<dynamic> teachers,
    bool isLoading,
    String? error,
  ) {
    if (isLoading && teachers.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading online teachers...'),
          ],
        ),
      );
    }

    if (error != null && teachers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ErrorWidget(
            error: error,
            onRetry: () =>
                ref.read(teachersProvider.notifier).fetchOnlineTeachers(),
          ),
        ),
      );
    }

    if (teachers.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: NoTeachersWidget(
            message: "No online teachers available",
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: teachers.length,
      itemBuilder: (context, index) {
        return ApiTeacherCard(teacher: teachers[index]);
      },
    );
  }

  // 🆕 Build Offline Teachers with Location State
  Widget _buildOfflineTeachers(
    List<dynamic> tuitions,
    bool isLoading,
    String? error,
    LocationState locationState,
  ) {
    if (isLoading && tuitions.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Searching nearby teachers...'),
            SizedBox(height: 8),
            Text(
              'Looking within 10km radius',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    if (error != null && tuitions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ErrorWidget(
            error: error,
            onRetry: _fetchOfflineTeachers,
          ),
        ),
      );
    }

    if (tuitions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              NoTeachersWidget(
                message: locationState.latitude != null
                    ? "📍 No teachers found within 10km of your location"
                    : "📍 Enable location to find nearby teachers",
              ),
              const SizedBox(height: 16),
              // 🆕 Show Enable Location or Refresh button
              if (locationState.latitude == null)
                ElevatedButton.icon(
                  onPressed: () async {
                    await ref
                        .read(locationProvider.notifier)
                        .getCurrentLocation();
                    _fetchOfflineTeachers();
                  },
                  icon: const Icon(Icons.location_on),
                  label: const Text('Enable Location'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                )
              else
                OutlinedButton.icon(
                  onPressed: _fetchOfflineTeachers,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Search Again'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary, width: 2),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        // 🆕 Location status banner
        if (locationState.latitude == null)
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.orange.shade200,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.location_off,
                  color: Colors.orange.shade700,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Location Disabled',
                        style: TextStyle(
                          color: Colors.orange.shade900,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Enable location to see distance and filter by 10km',
                        style: TextStyle(
                          color: Colors.orange.shade800,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    await ref
                        .read(locationProvider.notifier)
                        .getCurrentLocation();
                    _fetchOfflineTeachers();
                  },
                  child: const Text('Enable'),
                ),
              ],
            ),
          )
        else
          // Info Banner with count
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.primary.withOpacity(0.3),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.location_on,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Found ${tuitions.length} teacher${tuitions.length > 1 ? 's' : ''} within 10km',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Tuitions List
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: tuitions.length,
            itemBuilder: (context, index) {
              return TuitionCard(
                tuition: tuitions[index],
                onBookingSuccess: () {
                  // Refresh list after booking
                  _fetchOfflineTeachers();
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // 🆕 Show location dialog
  void _showLocationDialog() {
    final locationState = ref.read(locationProvider);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              locationState.latitude != null
                  ? Icons.location_on
                  : Icons.location_off,
              color: locationState.latitude != null
                  ? Colors.green
                  : Colors.red,
            ),
            const SizedBox(width: 8),
            const Text('Location Status'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (locationState.latitude != null) ...[
              const Text(
                'Location is enabled ✅',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 12),
              Text('Latitude: ${locationState.latitude!.toStringAsFixed(6)}'),
              Text('Longitude: ${locationState.longitude!.toStringAsFixed(6)}'),
              if (locationState.address != null) ...[
                const SizedBox(height: 8),
                Text(
                  locationState.address!,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ] else ...[
              const Text(
                'Location is disabled ⚠️',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Enable location to find teachers within 10km radius.',
                style: TextStyle(fontSize: 13),
              ),
            ],
          ],
        ),
        actions: [
          if (locationState.latitude == null)
            TextButton(
              onPressed: () => LocationService.openAppSettings(),
              child: const Text('Settings'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (locationState.latitude == null)
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.pop(context);
                await ref
                    .read(locationProvider.notifier)
                    .getCurrentLocation();
                _fetchOfflineTeachers();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.location_on),
              label: const Text('Enable'),
            ),
        ],
      ),
    );
  }

  // 🆕 Show enable location dialog
  void _showEnableLocationDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.location_off, color: Colors.orange),
            SizedBox(width: 8),
            Text('Enable Location'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'To find teachers near you within 10km, please enable location access.',
              style: TextStyle(fontSize: 14),
            ),
            SizedBox(height: 12),
            Text(
              'Without location, you can still see all available teachers, but distance information won\'t be shown.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Maybe Later'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.pop(context);
              await ref.read(locationProvider.notifier).getCurrentLocation();
              _fetchOfflineTeachers();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.location_on),
            label: const Text('Enable Now'),
          ),
        ],
      ),
    );
  }
}

// Error Widget for API failures
class ErrorWidget extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const ErrorWidget({super.key, required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline,
                color: Colors.red,
                size: 48,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "Failed to load teachers",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error.length > 150 ? "${error.substring(0, 150)}..." : error,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text("Retry"),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// No Teachers Widget
class NoTeachersWidget extends StatelessWidget {
  final String message;
  const NoTeachersWidget({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person_search,
                color: AppColors.primary,
                size: 56,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Try again later or check your location settings',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}