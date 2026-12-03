import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';

class SafetyTimelineService {
  static const String baseUrl = ApiConfig.baseUrl;

  static Future<Map<String, dynamic>> getSafetyTimeline() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null || token.isEmpty) {
      throw Exception('Please login to continue.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/safety-timeline'),
      headers: {'Authorization': 'Bearer $token'},
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(data['message'] ?? 'Failed to fetch safety timeline');
  }
}
