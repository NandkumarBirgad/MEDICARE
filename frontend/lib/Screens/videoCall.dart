import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:frontend/Providers/CallProvider.dart';
import 'package:frontend/Providers/videoCallProviders.dart';
import 'package:frontend/Service/LocationService.dart';
import 'package:frontend/Service/SocketService.dart';
import 'package:frontend/Service/videoCallService.dart';
import 'package:frontend/Service/webrtcService.dart';

class VideoCallController {
  final Ref ref;
  final VideoApiService apiService;
  final SocketService socketService;
  final WebRTCService webRTCService;
  final LocationService locationService;

  String? _currentRoomId;
  String? _remoteSocketId;
  StreamSubscription? _offerSubscription;
  StreamSubscription? _answerSubscription;
  StreamSubscription? _iceCandidateSubscription;
  StreamSubscription? _callEndedSubscription;
  StreamSubscription? _callConnectedSubscription;
  StreamSubscription? _userJoinedSubscription;

  VideoCallController({
    required this.ref,
    required this.apiService,
    required this.socketService,
    required this.webRTCService,
    required this.locationService,
  });

  // Main method: Handle emergency SOS button press
  Future<void> handleEmergencyCall() async {
    try {
      final callState = ref.read(callStateProvider.notifier);
      
      // Step 1: Update state to finding doctor
      callState.updateState(CallState.findingDoctor);

      // Step 2: Get current location
      final position = await locationService.getCurrentPosition();
      if (position == null) {
        callState.setError('Unable to get your location. Please enable location services.');
        return;
      }

      // Step 3: Find nearest available doctor
      final doctor = await apiService.findNearestDoctor(
        latitude: position.latitude,
        longitude: position.longitude,
        maxDistance: 50, // 50 km radius
      );

      if (doctor == null) {
        callState.setError('No doctors available nearby. Please try again later.');
        return;
      }

      // Step 4: Update state with doctor found
      callState.setDoctorFound(
        doctorId: doctor.doctorId,
        doctorName: doctor.name,
        specialization: doctor.specialization,
        distance: doctor.distance,
      );

      // Step 5: Initiate video call
      await initiateCall(
        doctorId: doctor.doctorId,
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (e) {
      print('❌ Error in emergency call: $e');
      ref.read(callStateProvider.notifier).setError('Failed to initiate emergency call: ${e.toString()}');
    }
  }

  // Initiate call with a specific doctor
  Future<void> initiateCall({
    required int doctorId,
    required double latitude,
    required double longitude,
  }) async {
    try {
      final callState = ref.read(callStateProvider.notifier);
      callState.updateState(CallState.initiatingCall);

      // Step 1: Call API to initiate video call
      final response = await apiService.initiateVideoCall(
        doctorId: doctorId,
        latitude: latitude,
        longitude: longitude,
      );

      _currentRoomId = response.roomId;

      callState.setCallInitiated(
        consultationId: response.consultationId,
        videoCallId: response.videoCallId,
        roomId: response.roomId,
      );

      // Step 2: Initialize WebRTC
      await _setupWebRTC();

      // Step 3: Connect to Socket.IO
      if (!socketService.isConnected) {
        socketService.connect();
        await Future.delayed(const Duration(seconds: 1)); // Wait for connection
      }

      // Step 4: Join the room
      socketService.joinRoom(response.roomId, response.videoCallId);

      // Step 5: Setup signaling listeners
      _setupSignalingListeners();

      print('✅ Call initiated successfully. Waiting for doctor to accept...');
    } catch (e) {
      print('❌ Error initiating call: $e');
      ref.read(callStateProvider.notifier).setError('Failed to initiate call: ${e.toString()}');
    }
  }

  // Setup WebRTC (initialize local stream and peer connection)
  Future<void> _setupWebRTC() async {
    try {
      // Initialize local stream (camera + microphone)
      final localStream = await webRTCService.initializeLocalStream(
        video: true,
        audio: true,
      );

      ref.read(callStateProvider.notifier).setLocalStream(localStream);

      // Create peer connection
      await webRTCService.initializePeerConnection();

      // Setup callbacks
      webRTCService.onIceCandidate = (RTCIceCandidate candidate) {
        if (_currentRoomId != null) {
          socketService.sendIceCandidate(
            _currentRoomId!,
            candidate.toMap(),
            _remoteSocketId,
          );
        }
      };

      // Listen for remote stream
      webRTCService.remoteStream.listen((stream) {
        ref.read(callStateProvider.notifier).setRemoteStream(stream);
      });

      // Listen for connection state changes
      webRTCService.connectionState.listen((state) {
        ref.read(callStateProvider.notifier).setConnectionState(state);
        
        if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
          ref.read(callStateProvider.notifier).setCallConnected();
        } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
                   state == RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
          // Handle connection failure
          endCall(reason: 'Connection failed');
        }
      });

      print('✅ WebRTC setup complete');
    } catch (e) {
      print('❌ Error setting up WebRTC: $e');
      rethrow;
    }
  }

  // Setup signaling listeners
  void _setupSignalingListeners() {
    // Listen for user joined (doctor joined)
    _userJoinedSubscription = socketService.onUserJoined.listen((data) async {
      print('👤 User joined: $data');
      _remoteSocketId = data['socketId'];

      // Create and send offer when doctor joins
      ref.read(callStateProvider.notifier).updateState(CallState.connecting);
      await _createAndSendOffer();
    });

    // Listen for offer (if doctor creates offer first)
    _offerSubscription = socketService.onOffer.listen((data) async {
      print('📨 Received offer');
      _remoteSocketId = data['fromSocketId'];
      
      final offer = RTCSessionDescription(
        data['offer']['sdp'],
        data['offer']['type'],
      );

      await webRTCService.setRemoteDescription(offer);
      await _createAndSendAnswer();
    });

    // Listen for answer
    _answerSubscription = socketService.onAnswer.listen((data) async {
      print('📨 Received answer');
      
      final answer = RTCSessionDescription(
        data['answer']['sdp'],
        data['answer']['type'],
      );

      await webRTCService.setRemoteDescription(answer);
    });

    // Listen for ICE candidates
    _iceCandidateSubscription = socketService.onIceCandidate.listen((data) async {
      print('🧊 Received ICE candidate');
      
      final candidate = RTCIceCandidate(
        data['candidate']['candidate'],
        data['candidate']['sdpMid'],
        data['candidate']['sdpMLineIndex'],
      );

      await webRTCService.addIceCandidate(candidate);
    });

    // Listen for call connected
    _callConnectedSubscription = socketService.onCallConnected.listen((data) {
      print('✅ Call connected!');
      ref.read(callStateProvider.notifier).setCallConnected();
    });

    // Listen for call ended
    _callEndedSubscription = socketService.onCallEnded.listen((data) {
      print('📞 Call ended by: ${data['endedBy']}');
      _handleCallEnded();
    });
  }

  // Create and send offer
  Future<void> _createAndSendOffer() async {
    try {
      final offer = await webRTCService.createOffer();
      
      if (_currentRoomId != null) {
        socketService.sendOffer(
          _currentRoomId!,
          offer.toMap(),
          _remoteSocketId,
        );
      }
    } catch (e) {
      print('❌ Error creating offer: $e');
    }
  }

  // Create and send answer
  Future<void> _createAndSendAnswer() async {
    try {
      final answer = await webRTCService.createAnswer();
      
      if (_currentRoomId != null && _remoteSocketId != null) {
        socketService.sendAnswer(
          _currentRoomId!,
          answer.toMap(),
          _remoteSocketId!,
        );
      }
    } catch (e) {
      print('❌ Error creating answer: $e');
    }
  }

  // Toggle microphone
  Future<void> toggleMicrophone() async {
    await webRTCService.toggleMicrophone();
    ref.read(callStateProvider.notifier).setMicrophoneEnabled(
      webRTCService.isMicrophoneEnabled,
    );
  }

  // Toggle camera
  Future<void> toggleCamera() async {
    await webRTCService.toggleCamera();
    ref.read(callStateProvider.notifier).setCameraEnabled(
      webRTCService.isCameraEnabled,
    );
  }

  // Switch camera (front/back)
  Future<void> switchCamera() async {
    await webRTCService.switchCamera();
  }

  // End call
  Future<void> endCall({String? reason}) async {
    try {
      final callData = ref.read(callStateProvider);
      
      if (_currentRoomId != null && callData.videoCallId != null) {
        socketService.endCall(
          _currentRoomId!,
          callData.videoCallId!,
          reason,
        );
      }

      _handleCallEnded();
    } catch (e) {
      print('❌ Error ending call: $e');
      _handleCallEnded();
    }
  }

  // Handle call ended
  void _handleCallEnded() {
    ref.read(callStateProvider.notifier).setCallEnded();
    _cleanup();
  }

  // Cleanup resources
  void _cleanup() {
    _offerSubscription?.cancel();
    _answerSubscription?.cancel();
    _iceCandidateSubscription?.cancel();
    _callEndedSubscription?.cancel();
    _callConnectedSubscription?.cancel();
    _userJoinedSubscription?.cancel();
    
    webRTCService.dispose();
    
    _currentRoomId = null;
    _remoteSocketId = null;
  }

  void dispose() {
    _cleanup();
  }
}

// Provider for VideoCallController
final videoCallControllerProvider = Provider.autoDispose<VideoCallController>((ref) {
  final controller = VideoCallController(
    ref: ref,
    apiService: ref.read(videoApiServiceProvider),
    socketService: ref.read(socketServiceProvider),
    webRTCService: ref.read(webRTCServiceProvider),
    locationService: ref.read(locationServiceProvider),
  );

  ref.onDispose(() {
    controller.dispose();
  });

  return controller;
});