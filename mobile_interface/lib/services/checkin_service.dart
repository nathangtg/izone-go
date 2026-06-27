import 'dart:convert';
import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/checkin_model.dart';

class CheckinService {
  Future<CheckinResponse> checkinNow(String checkinCode) async {
    final response = await ApiClient.post(ApiConstants.checkinNow, {
      'checkin_code': checkinCode,
    });

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      return CheckinResponse.fromJson(json);
    } else {
      final json = jsonDecode(response.body);
      throw Exception(json['message'] ?? 'Check-in failed. Please try again.');
    }
  }
}
