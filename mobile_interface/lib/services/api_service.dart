import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/timetable_class.dart';

class ApiService {
  // Use 10.0.2.2 for Android emulator to access localhost, or localhost for iOS simulator.
  // Make sure your python backend is running!
  static const String baseUrl = 'http://127.0.0.1:8000/api'; 

  Future<TimetableResponse> fetchTimetable() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/timetable'));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        return TimetableResponse.fromJson(data);
      } else {
        throw Exception('Failed to load timetable. Status Code: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching timetable: $e');
    }
  }
}
