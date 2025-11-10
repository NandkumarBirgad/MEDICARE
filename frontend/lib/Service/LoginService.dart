import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:frontend/Core/url.dart';
import 'package:frontend/models/UserModel.dart';

class AuthService {
  final Dio _dio = Dio(BaseOptions(baseUrl: backendUrl));
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<UserModel> login({
    required String role,
    required String email,
    required String password,
  }) async {
    String endpoint = '';

    switch (role.toLowerCase()) {
      case 'doctor':
        endpoint = '/doctors/login';
        break;
      case 'patient':
        endpoint = '/patients/login';
        break;
      case 'pharmacist':
        endpoint = '/pharmacist/login';
        break;
      default:
        throw Exception('Invalid role');
    }

    try {
      final response = await _dio.post(endpoint, data: {
        'email': email,
        'password': password,
      });

      if (response.statusCode == 200 && response.data['success'] == true) {
        final user = UserModel.fromJson(response.data);

        // ✅ Save Token & User Data Locally
        await _saveUserData(user);

        return user;
      } else {
        throw Exception(response.data['message'] ?? 'Login failed');
      }
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Network error');
    }
  }

  Future<void> _saveUserData(UserModel user) async {
    await _storage.write(key: 'token', value: user.token);
    await _storage.write(key: 'email', value: user.email);
    await _storage.write(key: 'role', value: user.role);
    await _storage.write(key: 'name', value: user.name );
    await _storage.write(key: 'id', value: user.id.toString());
  }

  Future<Map<String, String?>> getUserData() async {
    final token = await _storage.read(key: 'token');
    final email = await _storage.read(key: 'email');
    final role = await _storage.read(key: 'role');
    final name = await _storage.read(key: 'name');
    final id = await _storage.read(key: 'id');

    return {
      'token': token,
      'email': email,
      'role': role,
      'name': name,
      'id': id,
    };
  }

  Future<void> logout() async {
    await _storage.deleteAll();
  }

  Future<bool> isLoggedIn() async {
    final token = await _storage.read(key: 'token');
    return token != null && token.isNotEmpty;
  }
}
