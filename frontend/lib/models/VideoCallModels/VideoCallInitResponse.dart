class VideoCallInitResponse {
  final bool success;
  final int consultationId;
  final int videoCallId;
  final String roomId;
  final String message;

  VideoCallInitResponse({
    required this.success,
    required this.consultationId,
    required this.videoCallId,
    required this.roomId,
    required this.message,
  });

  factory VideoCallInitResponse.fromJson(Map<String, dynamic> json) {
    return VideoCallInitResponse(
      success: json['success'],
      consultationId: json['consultationId'],
      videoCallId: json['videoCallId'],
      roomId: json['roomId'],
      message: json['message'],
    );
  }
}