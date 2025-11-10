
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/Service/RegDoctor.dart';

import '../models/doctorRegistrationModel.dart';

final doctorServiceProvider = Provider<DoctorService>((ref) {
  return DoctorService();
});

class DoctorRegistrationState {
  final bool isLoading;
  final String? message;
  final bool success;

  DoctorRegistrationState({
    this.isLoading = false,
    this.message,
    this.success = false,
  });

  DoctorRegistrationState copyWith({
    bool? isLoading,
    String? message,
    bool? success,
  }) {
    return DoctorRegistrationState(
      isLoading: isLoading ?? this.isLoading,
      message: message ?? this.message,
      success: success ?? this.success,
    );
  }
}

class DoctorRegistrationNotifier extends StateNotifier<DoctorRegistrationState> {
  final DoctorService _doctorService;

  DoctorRegistrationNotifier(this._doctorService)
      : super(DoctorRegistrationState());

  Future<void> registerDoctor(Doctor doctor) async {
    state = state.copyWith(isLoading: true, message: null, success: false);

    final result = await _doctorService.registerDoctor(doctor);

    if (result['success'] == true) {
      state = state.copyWith(
        isLoading: false,
        message: result['message'] ?? 'Registration successful',
        success: true,
      );
    } else {
      state = state.copyWith(
        isLoading: false,
        message: result['message'] ?? 'Registration failed',
        success: false,
      );
    }
  }
}

/// ✅ 4. Provider for the notifier
final doctorRegistrationProvider =
    StateNotifierProvider<DoctorRegistrationNotifier, DoctorRegistrationState>(
  (ref) => DoctorRegistrationNotifier(ref.watch(doctorServiceProvider)),
);
