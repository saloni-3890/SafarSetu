import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

class SafetyReportService {
  static const String baseUrl = ApiConfig.baseUrl;

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<Map<String, dynamic>> getReports() async {
    final token = await _getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Please login to continue.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/safety-reports'),
      headers: {'Authorization': 'Bearer $token'},
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(data['message'] ?? 'Failed to fetch reports.');
  }

  static Future<Map<String, dynamic>> createReport({
    required double latitude,
    required double longitude,
    required String description,
    required String category,
  }) async {
    final token = await _getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Please login to continue.');
    }

    final response = await http.post(
      Uri.parse('$baseUrl/safety-reports'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'latitude': latitude,
        'longitude': longitude,
        'description': description,
        'category': category,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 201) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(data['message'] ?? 'Failed to submit report.');
  }

  static Future<Map<String, dynamic>> getNearbySafeZones({
    required double latitude,
    required double longitude,
    int radius = 3000,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/safe-zones/nearby'
        '?latitude=$latitude'
        '&longitude=$longitude'
        '&radius=$radius',
      ),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(data['message'] ?? 'Failed to fetch nearby facilities.');
  }
}
