import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:frontend/Providers/CallProvider.dart';
import 'package:frontend/Screens/videoCall.dart';

class VideoCallScreen extends ConsumerStatefulWidget {
  const VideoCallScreen({super.key});

  @override
  ConsumerState<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends ConsumerState<VideoCallScreen> {
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();

  @override
  void initState() {
    super.initState();
    _initializeRenderers();
  }

  Future<void> _initializeRenderers() async {
    await _localRenderer.initialize();
    await _remoteRenderer.initialize();
  }

  @override
  void dispose() {
    _localRenderer.dispose();
    _remoteRenderer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final callData = ref.watch(callStateProvider);
    final controller = ref.read(videoCallControllerProvider);

    // Update renderers when streams change
    if (callData.localStream != null && _localRenderer.srcObject == null) {
      _localRenderer.srcObject = callData.localStream;
    }
    if (callData.remoteStream != null && _remoteRenderer.srcObject == null) {
      _remoteRenderer.srcObject = callData.remoteStream;
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            // Remote video (full screen)
            if (callData.remoteStream != null)
              Positioned.fill(
                child: RTCVideoView(
                  _remoteRenderer,
                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                ),
              )
            else
              _buildWaitingScreen(callData),

            // Local video (small preview in corner)
            if (callData.localStream != null)
              Positioned(
                top: 20,
                right: 20,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 120,
                    height: 160,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white, width: 2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: RTCVideoView(
                      _localRenderer,
                      mirror: true,
                      objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                    ),
                  ),
                ),
              ),

            // Top bar with doctor info and status
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _buildTopBar(callData),
            ),

            // Bottom control buttons
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildControlButtons(controller, callData),
            ),

            // Connection status indicator
            if (callData.state == CallState.connecting)
              Positioned(
                top: 100,
                left: 0,
                right: 0,
                child: _buildConnectingIndicator(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildWaitingScreen(CallData callData) {
    String statusText = '';
    IconData statusIcon = Icons.phone;

    switch (callData.state) {
      case CallState.findingDoctor:
        statusText = 'Finding nearby doctor...';
        statusIcon = Icons.search;
        break;
      case CallState.doctorFound:
        statusText = 'Doctor found!\nConnecting...';
        statusIcon = Icons.check_circle;
        break;
      case CallState.initiatingCall:
      case CallState.ringing:
        statusText = 'Calling ${callData.doctorName ?? "doctor"}...';
        statusIcon = Icons.phone_in_talk;
        break;
      case CallState.connecting:
        statusText = 'Connecting...';
        statusIcon = Icons.sync;
        break;
      default:
        statusText = 'Connecting to call...';
        statusIcon = Icons.videocam;
    }

    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.blue.shade700,
              ),
              child: Icon(
                statusIcon,
                size: 60,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 30),
            Text(
              statusText,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 20),
            const CircularProgressIndicator(
              color: Colors.blue,
            ),
            if (callData.doctorName != null) ...[
              const SizedBox(height: 30),
              Text(
                'Dr. ${callData.doctorName}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 18,
                ),
              ),
              if (callData.doctorSpecialization != null)
                Text(
                  callData.doctorSpecialization!,
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 14,
                  ),
                ),
              if (callData.distance != null)
                Text(
                  '${callData.distance!.toStringAsFixed(1)} km away',
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 14,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(CallData callData) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withOpacity(0.7),
            Colors.transparent,
          ],
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.blue.shade700,
            ),
            child: const Icon(
              Icons.person,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  callData.doctorName ?? 'Doctor',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _getStatusText(callData.state),
                  style: TextStyle(
                    color: _getStatusColor(callData.state),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButtons(VideoCallController controller, CallData callData) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.black.withOpacity(0.8),
            Colors.transparent,
          ],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Microphone toggle
          _buildControlButton(
            icon: callData.isMicrophoneEnabled ? Icons.mic : Icons.mic_off,
            onPressed: () => controller.toggleMicrophone(),
            backgroundColor: callData.isMicrophoneEnabled
                ? Colors.white.withOpacity(0.2)
                : Colors.red,
            label: callData.isMicrophoneEnabled ? 'Mute' : 'Unmute',
          ),

          // End call button
          _buildControlButton(
            icon: Icons.call_end,
            onPressed: () async {
              await controller.endCall(reason: 'User ended call');
              if (mounted) {
                Navigator.of(context).pop();
              }
            },
            backgroundColor: Colors.red,
            isLarge: true,
          ),

          // Camera toggle
          _buildControlButton(
            icon: callData.isCameraEnabled ? Icons.videocam : Icons.videocam_off,
            onPressed: () => controller.toggleCamera(),
            backgroundColor: callData.isCameraEnabled
                ? Colors.white.withOpacity(0.2)
                : Colors.red,
            label: callData.isCameraEnabled ? 'Video' : 'No Video',
          ),

          // Switch camera
          _buildControlButton(
            icon: Icons.cameraswitch,
            onPressed: () => controller.switchCamera(),
            backgroundColor: Colors.white.withOpacity(0.2),
            label: 'Flip',
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required VoidCallback onPressed,
    required Color backgroundColor,
    bool isLarge = false,
    String? label,
  }) {
    final size = isLarge ? 70.0 : 55.0;
    final iconSize = isLarge ? 35.0 : 28.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: backgroundColor,
          ),
          child: IconButton(
            icon: Icon(icon, color: Colors.white, size: iconSize),
            onPressed: onPressed,
          ),
        ),
        if (label != null && !isLarge) ...[
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildConnectingIndicator() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.9),
        borderRadius: BorderRadius.circular(25),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          ),
          SizedBox(width: 10),
          Text(
            'Establishing connection...',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  String _getStatusText(CallState state) {
    switch (state) {
      case CallState.ringing:
        return 'Ringing...';
      case CallState.connecting:
        return 'Connecting...';
      case CallState.connected:
        return 'Connected';
      default:
        return 'Calling...';
    }
  }

  Color _getStatusColor(CallState state) {
    switch (state) {
      case CallState.connected:
        return Colors.green;
      case CallState.connecting:
        return Colors.orange;
      default:
        return Colors.white70;
    }
  }
}