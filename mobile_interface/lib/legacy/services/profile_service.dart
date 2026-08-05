import 'dart:convert';
import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/profile_model.dart';

class ProfileService {
  Future<ProfileModel> getProfile() async {
    final response = await ApiClient.get(ApiConstants.profile);

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      return ProfileModel.fromJson(json);
    } else {
      throw Exception('Failed to load profile.');
    }
  }
}
