import 'dart:convert';
import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/auth_model.dart';

class AuthService {
  Future<LoginResponse> login(LoginRequest request) async {
    final response = await ApiClient.post(ApiConstants.login, request.toJson());

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      return LoginResponse.fromJson(json);
    } else if (response.statusCode == 401) {
      throw Exception('Invalid Student ID or password.');
    } else {
      throw Exception('Something went wrong. Please try again.');
    }
  }
}
