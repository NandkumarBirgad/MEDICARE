import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

// Call State Enum
enum CallState {
  idle,
  findingDoctor,
  doctorFound,
  initiatingCall,
  ringing,
  connecting,
  connected,
  ended,
  rejected,
  error,
}

// Call Data Model
class CallData {
  final CallState state;
  final int? doctorId;
  final String? doctorName;
  final String? doctorSpecialization;
  final double? distance;
  final int? consultationId;
  final int? videoCallId;
  final String? roomId;
  final String? errorMessage;
  final MediaStream? localStream;
  final MediaStream? remoteStream;
  final bool isMicrophoneEnabled;
  final bool isCameraEnabled;
  final RTCPeerConnectionState? connectionState;

  CallData({
    required this.state,
    this.doctorId,
    this.doctorName,
    this.doctorSpecialization,
    this.distance,
    this.consultationId,
    this.videoCallId,
    this.roomId,
    this.errorMessage,
    this.localStream,
    this.remoteStream,
    this.isMicrophoneEnabled = true,
    this.isCameraEnabled = true,
    this.connectionState,
  });

  CallData copyWith({
    CallState? state,
    int? doctorId,
    String? doctorName,
    String? doctorSpecialization,
    double? distance,
    int? consultationId,
    int? videoCallId,
    String? roomId,
    String? errorMessage,
    MediaStream? localStream,
    MediaStream? remoteStream,
    bool? isMicrophoneEnabled,
    bool? isCameraEnabled,
    RTCPeerConnectionState? connectionState,
  }) {
    return CallData(
      state: state ?? this.state,
      doctorId: doctorId ?? this.doctorId,
      doctorName: doctorName ?? this.doctorName,
      doctorSpecialization: doctorSpecialization ?? this.doctorSpecialization,
      distance: distance ?? this.distance,
      consultationId: consultationId ?? this.consultationId,
      videoCallId: videoCallId ?? this.videoCallId,
      roomId: roomId ?? this.roomId,
      errorMessage: errorMessage ?? this.errorMessage,
      localStream: localStream ?? this.localStream,
      remoteStream: remoteStream ?? this.remoteStream,
      isMicrophoneEnabled: isMicrophoneEnabled ?? this.isMicrophoneEnabled,
      isCameraEnabled: isCameraEnabled ?? this.isCameraEnabled,
      connectionState: connectionState ?? this.connectionState,
    );
  }

  // Check if call is active
  bool get isActive {
    return state == CallState.ringing ||
        state == CallState.connecting ||
        state == CallState.connected;
  }

  // Check if call can be ended
  bool get canEnd {
    return state == CallState.ringing ||
        state == CallState.connecting ||
        state == CallState.connected;
  }
}

// Call State Notifier
class CallStateNotifier extends StateNotifier<CallData> {
  CallStateNotifier()
      : super(CallData(
          state: CallState.idle,
          isMicrophoneEnabled: true,
          isCameraEnabled: true,
        ));

  void updateState(CallState newState) {
    state = state.copyWith(state: newState);
  }

  void setDoctorFound({
    required int doctorId,
    required String doctorName,
    String? specialization,
    required double distance,
  }) {
    state = state.copyWith(
      state: CallState.doctorFound,
      doctorId: doctorId,
      doctorName: doctorName,
      doctorSpecialization: specialization,
      distance: distance,
    );
  }

  void setCallInitiated({
    required int consultationId,
    required int videoCallId,
    required String roomId,
  }) {
    state = state.copyWith(
      state: CallState.ringing,
      consultationId: consultationId,
      videoCallId: videoCallId,
      roomId: roomId,
    );
  }

  void setCallConnected() {
    state = state.copyWith(state: CallState.connected);
  }

  void setCallEnded() {
    state = state.copyWith(state: CallState.ended);
  }

  void setCallRejected() {
    state = state.copyWith(state: CallState.rejected);
  }

  void setError(String errorMessage) {
    state = state.copyWith(
      state: CallState.error,
      errorMessage: errorMessage,
    );
  }

  void setLocalStream(MediaStream? stream) {
    state = state.copyWith(localStream: stream);
  }

  void setRemoteStream(MediaStream? stream) {
    state = state.copyWith(remoteStream: stream);
  }

  void setMicrophoneEnabled(bool enabled) {
    state = state.copyWith(isMicrophoneEnabled: enabled);
  }

  void setCameraEnabled(bool enabled) {
    state = state.copyWith(isCameraEnabled: enabled);
  }

  void setConnectionState(RTCPeerConnectionState connectionState) {
    state = state.copyWith(connectionState: connectionState);
  }

  void reset() {
    state = CallData(
      state: CallState.idle,
      isMicrophoneEnabled: true,
      isCameraEnabled: true,
    );
  }
}

// Provider for CallStateNotifier
final callStateProvider = StateNotifierProvider<CallStateNotifier, CallData>((ref) {
  return CallStateNotifier();
});

// Computed providers for specific state checks
final isCallActiveProvider = Provider<bool>((ref) {
  final callData = ref.watch(callStateProvider);
  return callData.isActive;
});

final canEndCallProvider = Provider<bool>((ref) {
  final callData = ref.watch(callStateProvider);
  return callData.canEnd;
});