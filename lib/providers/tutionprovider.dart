// lib/providers/tutionprovider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gyan_dooth/models/tution_model.dart';
import 'package:gyan_dooth/services/tutionapiservice.dart';
import 'dart:math' show cos, sqrt, asin;

// State for tuitions
class TuitionState {
  final List<Tuition> tuitions;
  final bool isLoading;
  final String? error;

  TuitionState({
    this.tuitions = const [],
    this.isLoading = false,
    this.error,
  });

  TuitionState copyWith({
    List<Tuition>? tuitions,
    bool? isLoading,
    String? error,
  }) {
    return TuitionState(
      tuitions: tuitions ?? this.tuitions,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

// 🆕 Helper: Calculate distance between two coordinates (Haversine formula)
double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
  const p = 0.017453292519943295; // Math.PI / 180
  final a = 0.5 -
      cos((lat2 - lat1) * p) / 2 +
      cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
  return 12742 * asin(sqrt(a)); // 2 * R; R = 6371 km
}

// StateNotifier for managing tuition state
class TuitionNotifier extends StateNotifier<TuitionState> {
  TuitionNotifier() : super(TuitionState());

  // Fetch tuitions with student location and calculate distances
  Future<void> fetchTuitions({
    double? studentLat,
    double? studentLng,
    double radius = 10.0,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      print('📍 Fetching tuitions near: lat=$studentLat, lng=$studentLng, radius=${radius}km');
      
      // Fetch all tuitions from API
      final response = await TuitionApiService.fetchTuitions();
      
      print('✅ Raw tuitions fetched: ${response.count} items');

      List<Tuition> tuitions = response.data;

      // 🆕 Calculate distance and filter if student location is provided
      if (studentLat != null && studentLng != null) {
        tuitions = tuitions.map((tuition) {
          final distance = calculateDistance(
            studentLat,
            studentLng,
            tuition.location.lat,
            tuition.location.lng,
          );
          return tuition.copyWith(distanceKm: distance);
        }).where((tuition) {
          // Filter within radius
          return tuition.distanceKm != null && tuition.distanceKm! <= radius;
        }).toList();

        // Sort by distance (nearest first)
        tuitions.sort((a, b) => a.distanceKm!.compareTo(b.distanceKm!));
        
        print('✅ Filtered tuitions within ${radius}km: ${tuitions.length} items');
      }

      state = state.copyWith(
        tuitions: tuitions,
        isLoading: false,
      );
    } catch (e) {
      print('❌ Error in TuitionNotifier: $e');
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  // Fetch offline tuitions only with location
  Future<void> fetchOfflineTuitions({
    double? studentLat,
    double? studentLng,
    double radius = 10.0,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      print('📍 Fetching offline tuitions near: lat=$studentLat, lng=$studentLng');
      
      // Fetch only offline tuitions
      final response = await TuitionApiService.fetchTuitionsWithFilters(
        mode: 'offline',
      );

      List<Tuition> tuitions = response.data;

      // Calculate distance and filter if student location is provided
      if (studentLat != null && studentLng != null) {
        tuitions = tuitions.map((tuition) {
          final distance = calculateDistance(
            studentLat,
            studentLng,
            tuition.location.lat,
            tuition.location.lng,
          );
          return tuition.copyWith(distanceKm: distance);
        }).where((tuition) {
          return tuition.distanceKm != null && tuition.distanceKm! <= radius;
        }).toList();

        tuitions.sort((a, b) => a.distanceKm!.compareTo(b.distanceKm!));
        
        print('✅ Filtered offline tuitions within ${radius}km: ${tuitions.length} items');
      }

      state = state.copyWith(
        tuitions: tuitions,
        isLoading: false,
      );
    } catch (e) {
      print('❌ Error fetching offline tuitions: $e');
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  // Refresh data
  Future<void> refresh({
    double? studentLat,
    double? studentLng,
    double radius = 10.0,
  }) async {
    await fetchTuitions(
      studentLat: studentLat,
      studentLng: studentLng,
      radius: radius,
    );
  }
}

// Provider for tuition state
final tuitionProvider = StateNotifierProvider<TuitionNotifier, TuitionState>(
  (ref) => TuitionNotifier(),
);

// Convenience providers
final offlineTuitionsProvider = Provider<List<Tuition>>((ref) {
  final tuitions = ref.watch(tuitionProvider).tuitions;
  return tuitions.where((t) => t.mode == 'offline').toList();
});

final tuitionLoadingProvider = Provider<bool>((ref) {
  return ref.watch(tuitionProvider).isLoading;
});

final tuitionErrorProvider = Provider<String?>((ref) {
  return ref.watch(tuitionProvider).error;
});