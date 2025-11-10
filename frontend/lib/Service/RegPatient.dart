import 'package:dio/dio.dart';
import 'package:frontend/Core/url.dart';
import 'package:frontend/models/patientRegModel.dart';
import 'dart:convert'; // Required for formatting the JSON data for printing

class PatientService {
  // NOTE: For Android Emulators, use 'http://10.0.2.2:5000' to reach the host machine.
  final String _baseUrl = '$backendUrl/patients'; 

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: '$backendUrl/patients', 
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'Content-Type': 'application/json'},
    ),
  );

  Future<Map<String, dynamic>> registerPatient(Patient patient) async {
    const String endpoint = '/register';
    final Map<String, dynamic> requestData = patient.toJson();

    print('--- Patient Registration Service ---');
    print('Request URL: $_baseUrl$endpoint');
    print('Request Method: POST');
    
    // Pretty print the JSON data being sent
    final encoder = JsonEncoder.withIndent('  ');
    print('Sending Data:');
    print(encoder.convert(requestData));
    print('------------------------------------');
    
    try {
      final response = await _dio.post(
        endpoint,
        data: requestData,
      );

      print('API Response Status: ${response.statusCode}');
      print('API Response Data: ${response.data}');
      print('------------------------------------');

      return response.data;
      
    } on DioException catch (e) {
      print('--- DioException Caught ---');
      if (e.response != null) {
        // Error response received from the server (e.g., 400, 404, 500)
        print('Error Status Code: ${e.response!.statusCode}');
        print('Error Response Data: ${e.response!.data}');
        return e.response!.data;
      } else {
        // Connection error (timeout, connection refused, no internet)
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