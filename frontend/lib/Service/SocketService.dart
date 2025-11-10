import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/Core/url.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

class SocketService {
  IO.Socket? _socket;
  final String serverUrl = backendUrl; // Change YOUR_IP to your local IP
  final String? token;
  
  // Stream controllers for different events
  final _roomJoinedController = StreamController<Map<String, dynamic>>.broadcast();
  final _userJoinedController = StreamController<Map<String, dynamic>>.broadcast();
  final _userLeftController = StreamController<Map<String, dynamic>>.broadcast();
  final _offerController = StreamController<Map<String, dynamic>>.broadcast();
  final _answerController = StreamController<Map<String, dynamic>>.broadcast();
  final _iceCandidateController = StreamController<Map<String, dynamic>>.broadcast();
  final _callEndedController = StreamController<Map<String, dynamic>>.broadcast();
  final _callRejectedController = StreamController<Map<String, dynamic>>.broadcast();
  final _callAcceptedController = StreamController<Map<String, dynamic>>.broadcast();
  final _callConnectedController = StreamController<Map<String, dynamic>>.broadcast();
  final _incomingCallController = StreamController<Map<String, dynamic>>.broadcast();
  final _errorController = StreamController<Map<String, dynamic>>.broadcast();

  // Getters for streams
  Stream<Map<String, dynamic>> get onRoomJoined => _roomJoinedController.stream;
  Stream<Map<String, dynamic>> get onUserJoined => _userJoinedController.stream;
  Stream<Map<String, dynamic>> get onUserLeft => _userLeftController.stream;
  Stream<Map<String, dynamic>> get onOffer => _offerController.stream;
  Stream<Map<String, dynamic>> get onAnswer => _answerController.stream;
  Stream<Map<String, dynamic>> get onIceCandidate => _iceCandidateController.stream;
  Stream<Map<String, dynamic>> get onCallEnded => _callEndedController.stream;
  Stream<Map<String, dynamic>> get onCallRejected => _callRejectedController.stream;
  Stream<Map<String, dynamic>> get onCallAccepted => _callAcceptedController.stream;
  Stream<Map<String, dynamic>> get onCallConnected => _callConnectedController.stream;
  Stream<Map<String, dynamic>> get onIncomingCall => _incomingCallController.stream;
  Stream<Map<String, dynamic>> get onError => _errorController.stream;

  SocketService(this.token);

  void connect() {
    if (_socket != null && _socket!.connected) {
      print('Socket already connected');
      return;
    }

    _socket = IO.io(
      serverUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .setAuth({'token': token})
          .build(),
    );

    _setupEventListeners();
    _socket!.connect();

    _socket!.onConnect((_) {
      print('✅ Socket connected: ${_socket!.id}');
    });

    _socket!.onDisconnect((_) {
      print('❌ Socket disconnected');
    });

    _socket!.onConnectError((error) {
      print('Connection Error: $error');
      _errorController.add({'type': 'connection_error', 'message': error.toString()});
    });
  }

  void _setupEventListeners() {
    // Room events
    _socket!.on('room-joined', (data) {
      print('Room joined: $data');
      _roomJoinedController.add(Map<String, dynamic>.from(data));
    });

    _socket!.on('user-joined', (data) {
      print('User joined: $data');
      _userJoinedController.add(Map<String, dynamic>.from(data));
    });

    _socket!.on('user-left', (data) {
      print('User left: $data');
      _userLeftController.add(Map<String, dynamic>.from(data));
    });

    // WebRTC signaling events
    _socket!.on('offer', (data) {
      print('Received offer');
      _offerController.add(Map<String, dynamic>.from(data));
    });

    _socket!.on('answer', (data) {
      print('Received answer');
      _answerController.add(Map<String, dynamic>.from(data));
    });

    _socket!.on('ice-candidate', (data) {
      print('Received ICE candidate');
      _iceCandidateController.add(Map<String, dynamic>.from(data));
    });

    // Call control events
    _socket!.on('call-ended', (data) {
      print('Call ended: $data');
      _callEndedController.add(Map<String, dynamic>.from(data));
    });

    _socket!.on('call-rejected', (data) {
      print('Call rejected: $data');
      _callRejectedController.add(Map<String, dynamic>.from(data));
    });

    _socket!.on('call-accepted', (data) {
      print('Call accepted: $data');
      _callAcceptedController.add(Map<String, dynamic>.from(data));
    });

    _socket!.on('call-connected', (data) {
      print('Call connected: $data');
      _callConnectedController.add(Map<String, dynamic>.from(data));
    });

    _socket!.on('incoming-call', (data) {
      print('Incoming call: $data');
      _incomingCallController.add(Map<String, dynamic>.from(data));
    });

    // Error events
    _socket!.on('error', (data) {
      print('Socket error: $data');
      _errorController.add(Map<String, dynamic>.from(data));
    });
  }

  // Emit methods
  void joinRoom(String roomId, int videoCallId) {
    print('Joining room: $roomId');
    _socket!.emit('join-room', {
      'roomId': roomId,
      'videoCallId': videoCallId,
    });
  }

  void sendOffer(String roomId, Map<String, dynamic> offer, String? targetSocketId) {
    print('Sending offer to room: $roomId');
    _socket!.emit('offer', {
      'roomId': roomId,
      'offer': offer,
      'targetSocketId': targetSocketId,
    });
  }

  void sendAnswer(String roomId, Map<String, dynamic> answer, String targetSocketId) {
    print('Sending answer to: $targetSocketId');
    _socket!.emit('answer', {
      'roomId': roomId,
      'answer': answer,
      'targetSocketId': targetSocketId,
    });
  }

  void sendIceCandidate(String roomId, Map<String, dynamic> candidate, String? targetSocketId) {
    _socket!.emit('ice-candidate', {
      'roomId': roomId,
      'candidate': candidate,
      'targetSocketId': targetSocketId,
    });
  }

  void endCall(String roomId, int videoCallId, String? reason) {
    print('Ending call: $videoCallId');
    _socket!.emit('end-call', {
      'roomId': roomId,
      'videoCallId': videoCallId,
      'reason': reason ?? 'User ended call',
    });
  }

  void rejectCall(String roomId, int videoCallId) {
    print('Rejecting call: $videoCallId');
    _socket!.emit('reject-call', {
      'roomId': roomId,
      'videoCallId': videoCallId,
    });
  }

  void sendConnectionQuality(String roomId, String quality, List<String> issues) {
    _socket!.emit('connection-quality', {
      'roomId': roomId,
      'quality': quality,
      'issues': issues,
    });
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }

  void dispose() {
    _roomJoinedController.close();
    _userJoinedController.close();
    _userLeftController.close();
    _offerController.close();
    _answerController.close();
    _iceCandidateController.close();
    _callEndedController.close();
    _callRejectedController.close();
    _callAcceptedController.close();
    _callConnectedController.close();
    _incomingCallController.close();
    _errorController.close();
    disconnect();
  }

  bool get isConnected => _socket?.connected ?? false;
}

// Provider for SocketService
final socketServiceProvider = Provider<SocketService>((ref) {
  final token = ref.watch(tokenProvider);
  final service = SocketService(token);
  
  ref.onDispose(() {
    service.dispose();
  });
  
  return service;
});

// Placeholder for tokenProvider
final tokenProvider = StateProvider<String?>((ref) => null);