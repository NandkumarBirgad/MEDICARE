import 'package:dio/dio.dart';
import 'package:frontend/Core/url.dart';
import 'package:frontend/models/VideoCallModels/DoctorMatch.dart';
import 'package:frontend/models/VideoCallModels/VideoCallInitResponse.dart';

class VideoApiService {
  final Dio _dio;
  final String baseUrl = backendUrl; // Change YOUR_IP to your local IP

  VideoApiService(String token) : _dio = Dio() {
    _dio.options.baseUrl = baseUrl;
    _dio.options.connectTimeout = const Duration(seconds: 10);
    _dio.options.receiveTimeout = const Duration(seconds: 10);
    
      _dio.options.headers['Authorization'] = 'Bearer $token';
    

    // Add logging interceptor
    _dio.interceptors.add(LogInterceptor(
      requestBody: true,
      responseBody: true,
      error: true,
    ));
  }

  Future<DoctorMatch?> findNearestDoctor({
    required double latitude,
    required double longitude,
    String? specialization,
    double maxDistance = 50,
  }) async {
    try {
      final response = await _dio.post('/video-callss/find-doctor', data: {
        'latitude': latitude,
        'longitude': longitude,
        'specialization': specialization,
        'maxDistance': maxDistance,
      });

      if (response.data['success'] == true && response.data['doctor'] != null) {
        return DoctorMatch.fromJson(response.data['doctor']);
      }
      return null;
    } on DioException catch (e) {
      print('Error finding doctor: ${e.message}');
      rethrow;
    }
  }

  // Initiate video call
  Future<VideoCallInitResponse> initiateVideoCall({
    required int doctorId,
    required double latitude,
    required double longitude,
  }) async {
    try {
      final response = await _dio.post('/video-calls/initiate', data: {
        'doctorId': doctorId,
        'patientLocation': {
          'latitude': latitude,
          'longitude': longitude,
        },
      });

      return VideoCallInitResponse.fromJson(response.data);
    } on DioException catch (e) {
      print('Error initiating video call: ${e.message}');
      rethrow;
    }
  }

  // Accept incoming call (for doctors)
  Future<Map<String, dynamic>> acceptCall(int videoCallId) async {
    try {
      final response = await _dio.post('/video-calls/accept/$videoCallId');
      return response.data;
    } on DioException catch (e) {
      print('Error accepting call: ${e.message}');
      rethrow;
    }
  }

  // Reject call
  Future<void> rejectCall(int videoCallId, String? reason) async {
    try {
      await _dio.post('/video-calls/reject/$videoCallId', data: {
        'reason': reason ?? 'Call rejected',
      });
    } on DioException catch (e) {
      print('Error rejecting call: ${e.message}');
      rethrow;
    }
  }

  // Get call history
  Future<List<dynamic>> getCallHistory({int limit = 20}) async {
    try {
      final response = await _dio.get('/video-calls/history', queryParameters: {
        'limit': limit,
      });
      return response.data['calls'] ?? [];
    } on DioException catch (e) {
      print('Error getting call history: ${e.message}');
      rethrow;
    }
  }

  // Get call details
  Future<Map<String, dynamic>?> getCallDetails(int videoCallId) async {
    try {
      final response = await _dio.get('/video-calls/$videoCallId');
      if (response.data['success'] == true) {
        return response.data['call'];
      }
      return null;
    } on DioException catch (e) {
      print('Error getting call details: ${e.message}');
      rethrow;
    }
  }
}