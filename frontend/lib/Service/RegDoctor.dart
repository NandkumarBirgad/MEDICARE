import 'package:dio/dio.dart';
import 'package:frontend/Core/url.dart';
import 'package:frontend/models/doctorRegistrationModel.dart';
import 'dart:convert'; // Import for pretty printing JSON

class DoctorService {
  // Use 10.0.2.2 for Android emulator to access host machine's localhost
  // If running on iOS simulator or web, 'http://localhost:5000' is fine
  final String _baseUrl = 'http://localhost:5000/api/doctors'; 
  
  final Dio _dio = Dio(BaseOptions(
    baseUrl: '$backendUrl/doctors',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    headers: {'Content-Type': 'application/json'},
  ));

  Future<Map<String, dynamic>> registerDoctor(Doctor doctor) async {
    const String endpoint = '/register';
    final Map<String, dynamic> requestData = doctor.toJson();

    print('--- Doctor Registration Service ---');
    print('URL: $_baseUrl$endpoint');
    print('Sending Data:');
    // Use jsonEncode and JsonEncoder to format the JSON for readability in the console
    final encoder = JsonEncoder.withIndent('  ');
    print(encoder.convert(requestData));
    print('-----------------------------------');
    
    try {
      final response = await _dio.post(
        endpoint,
        data: requestData,
      );

      print('API Response Status: ${response.statusCode}');
      print('API Response Data: ${response.data}');
      print('-----------------------------------');

      return response.data;
      
    } on DioException catch (e) {
      print('--- DioException Caught ---');
      if (e.response != null) {
        print('Error Status Code: ${e.response!.statusCode}');
        print('Error Response Data: ${e.response!.data}');
        // Return the error data sent by the backend (e.g., validation messages)
        return e.response!.data;
      } else {
        // Network or connection errors (no response received)
        print('Error Type: ${e.type}');
        print('Error Message: ${e.message}');
        return {'success': false, 'message': 'Unable to connect to server'};
      }
    } catch (e) {
      print('--- General Exception Caught ---');
      print('Exception: $e');
      return {'success': false, 'message': e.toString()};
    }
  }
}