import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gyan_dooth/services/locationservice.dart';

class LocationState {
  final double? latitude;
  final double? longitude;
  final String? address;
  final bool isLoading;
  final String? error;

  LocationState({
    this.latitude,
    this.longitude,
    this.address,
    this.isLoading = false,
    this.error,
  });

  LocationState copyWith({
    double? latitude,
    double? longitude,
    String? address,
    bool? isLoading,
    String? error,
  }) {
    return LocationState(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class LocationNotifier extends StateNotifier<LocationState> {
  LocationNotifier() : super(LocationState());

  /// Get current location
  Future<void> getCurrentLocation() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final position = await LocationService.getCurrentLocation();

      if (position != null) {
        // Try to get address from coordinates
        final address = await LocationService.getAddressFromCoordinates(
          position.latitude,
          position.longitude,
        );

        state = state.copyWith(
          latitude: position.latitude,
          longitude: position.longitude,
          address: address,
          isLoading: false,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Could not get current location',
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Get coordinates from address
  Future<void> getLocationFromAddress(String address) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final coords = await LocationService.getCoordinatesFromAddress(address);

      if (coords != null) {
        state = state.copyWith(
          latitude: coords['lat'],
          longitude: coords['lng'],
          address: address,
          isLoading: false,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Could not find location for this address',
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Clear location
  void clearLocation() {
    state = LocationState();
  }
}

final locationProvider = StateNotifierProvider<LocationNotifier, LocationState>(
  (ref) => LocationNotifier(),
);