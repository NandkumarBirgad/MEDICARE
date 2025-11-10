import 'dart:async';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class WebRTCService {
  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  MediaStream? _remoteStream;

  final _localStreamController = StreamController<MediaStream?>.broadcast();
  final _remoteStreamController = StreamController<MediaStream?>.broadcast();
  final _connectionStateController = StreamController<RTCPeerConnectionState>.broadcast();

  Stream<MediaStream?> get localStream => _localStreamController.stream;
  Stream<MediaStream?> get remoteStream => _remoteStreamController.stream;
  Stream<RTCPeerConnectionState> get connectionState => _connectionStateController.stream;

  MediaStream? get currentLocalStream => _localStream;
  MediaStream? get currentRemoteStream => _remoteStream;

  // ICE servers configuration (Google STUN + Twilio TURN)
final Map<String, dynamic> _configuration = {
  'iceServers': [
    {
      'urls': 'stun:global.stun.twilio.com:3478',
    },
    {
      'urls': 'turn:global.turn.twilio.com:3478?transport=udp',
      'username': 'bbc3392ee4828eb3db0d283277c2c333bfede3a3a23cfc4e270ab63c0566bbc2',
      'credential': 'UtHx9GKSf8ImaW0Y/DcGRnqLu6Q1TrpHFs05AlAMwog=',
    },
    {
      'urls': 'turn:global.turn.twilio.com:3478?transport=tcp',
      'username': 'bbc3392ee4828eb3db0d283277c2c333bfede3a3a23cfc4e270ab63c0566bbc2',
      'credential': 'UtHx9GKSf8ImaW0Y/DcGRnqLu6Q1TrpHFs05AlAMwog=',
    },
    {
      'urls': 'turn:global.turn.twilio.com:443?transport=tcp',
      'username': 'bbc3392ee4828eb3db0d283277c2c333bfede3a3a23cfc4e270ab63c0566bbc2',
      'credential': 'UtHx9GKSf8ImaW0Y/DcGRnqLu6Q1TrpHFs05AlAMwog=',
    },
  ],
  'sdpSemantics': 'unified-plan',
};

  final Map<String, dynamic> _constraints = {
    'mandatory': {},
    'optional': [
      {'DtlsSrtpKeyAgreement': true},
    ],
  };

  // Callbacks for signaling
  Function(RTCSessionDescription)? onOfferCreated;
  Function(RTCSessionDescription)? onAnswerCreated;
  Function(RTCIceCandidate)? onIceCandidate;

  // Initialize local media stream (camera + microphone)
  Future<MediaStream?> initializeLocalStream({
    bool video = true,
    bool audio = true,
  }) async {
    try {
      final Map<String, dynamic> mediaConstraints = {
        'audio': audio,
        'video': video
            ? {
                'facingMode': 'user',
                'optional': [
                  {'minWidth': '640'},
                  {'minHeight': '480'},
                  {'maxWidth': '1280'},
                  {'maxHeight': '720'},
                ],
              }
            : false,
      };

      _localStream = await navigator.mediaDevices.getUserMedia(mediaConstraints);
      _localStreamController.add(_localStream);
      
      print('✅ Local stream initialized');
      return _localStream;
    } catch (e) {
      print('❌ Error initializing local stream: $e');
      rethrow;
    }
  }

  Future<void> initializePeerConnection() async {
    try {
      _peerConnection = await createPeerConnection(_configuration, _constraints);

      if (_localStream != null) {
        _localStream!.getTracks().forEach((track) {
          _peerConnection!.addTrack(track, _localStream!);
        });
      }

      _peerConnection!.onIceCandidate = (RTCIceCandidate candidate) {
        print('🧊 ICE candidate generated');
        onIceCandidate?.call(candidate);
      };

      // Listen for remote stream
      _peerConnection!.onTrack = (RTCTrackEvent event) {
        print('📹 Remote track received');
        if (event.streams.isNotEmpty) {
          _remoteStream = event.streams[0];
          _remoteStreamController.add(_remoteStream);
        }
      };

      // Listen for connection state changes
      _peerConnection!.onConnectionState = (RTCPeerConnectionState state) {
        print('🔗 Connection state: $state');
        _connectionStateController.add(state);
      };

      // Listen for ICE connection state
      _peerConnection!.onIceConnectionState = (RTCIceConnectionState state) {
        print('🧊 ICE connection state: $state');
      };

      print('✅ Peer connection created');
    } catch (e) {
      print('❌ Error creating peer connection: $e');
      rethrow;
    }
  }

  // Create and send offer (initiator)
  Future<RTCSessionDescription> createOffer() async {
    try {
      RTCSessionDescription offer = await _peerConnection!.createOffer({
        'offerToReceiveAudio': true,
        'offerToReceiveVideo': true,
      });

      await _peerConnection!.setLocalDescription(offer);
      print('✅ Offer created and set as local description');

      onOfferCreated?.call(offer);
      return offer;
    } catch (e) {
      print('❌ Error creating offer: $e');
      rethrow;
    }
  }

  // Create and send answer (receiver)
  Future<RTCSessionDescription> createAnswer() async {
    try {
      RTCSessionDescription answer = await _peerConnection!.createAnswer({
        'offerToReceiveAudio': true,
        'offerToReceiveVideo': true,
      });

      await _peerConnection!.setLocalDescription(answer);
      print('✅ Answer created and set as local description');

      onAnswerCreated?.call(answer);
      return answer;
    } catch (e) {
      print('❌ Error creating answer: $e');
      rethrow;
    }
  }

  // Set remote description from offer
  Future<void> setRemoteDescription(RTCSessionDescription description) async {
    try {
      await _peerConnection!.setRemoteDescription(description);
      print('✅ Remote description set');
    } catch (e) {
      print('❌ Error setting remote description: $e');
      rethrow;
    }
  }

  // Add ICE candidate received from remote peer
  Future<void> addIceCandidate(RTCIceCandidate candidate) async {
    try {
      await _peerConnection!.addCandidate(candidate);
      print('✅ ICE candidate added');
    } catch (e) {
      print('❌ Error adding ICE candidate: $e');
    }
  }

  // Toggle microphone
  Future<void> toggleMicrophone() async {
    if (_localStream != null) {
      final audioTrack = _localStream!.getAudioTracks().first;
      audioTrack.enabled = !audioTrack.enabled;
      print('🎤 Microphone ${audioTrack.enabled ? "enabled" : "disabled"}');
    }
  }

  // Toggle camera
  Future<void> toggleCamera() async {
    if (_localStream != null) {
      final videoTrack = _localStream!.getVideoTracks().first;
      videoTrack.enabled = !videoTrack.enabled;
      print('📹 Camera ${videoTrack.enabled ? "enabled" : "disabled"}');
    }
  }

  // Switch camera (front/back)
  Future<void> switchCamera() async {
    if (_localStream != null) {
      final videoTrack = _localStream!.getVideoTracks().first;
      await Helper.switchCamera(videoTrack);
      print('📹 Camera switched');
    }
  }

  // Get microphone status
  bool get isMicrophoneEnabled {
    if (_localStream != null && _localStream!.getAudioTracks().isNotEmpty) {
      return _localStream!.getAudioTracks().first.enabled;
    }
    return false;
  }

  // Get camera status
  bool get isCameraEnabled {
    if (_localStream != null && _localStream!.getVideoTracks().isNotEmpty) {
      return _localStream!.getVideoTracks().first.enabled;
    }
    return false;
  }

  // Clean up resources
  Future<void> dispose() async {
    print('🧹 Cleaning up WebRTC resources');

    _localStream?.getTracks().forEach((track) {
      track.stop();
    });
    _localStream?.dispose();
    _localStream = null;

    _remoteStream?.dispose();
    _remoteStream = null;

    await _peerConnection?.close();
    _peerConnection?.dispose();
    _peerConnection = null;

    _localStreamController.close();
    _remoteStreamController.close();
    _connectionStateController.close();

    print('✅ WebRTC cleanup complete');
  }

  // Get connection statistics
  Future<List<StatsReport>> getStats() async {
    if (_peerConnection != null) {
      return await _peerConnection!.getStats();
    }
    return [];
  }
}

// Provider for WebRTCService
final webRTCServiceProvider = Provider.autoDispose<WebRTCService>((ref) {
  final service = WebRTCService();
  
  ref.onDispose(() {
    service.dispose();
  });
  
  return service;
});