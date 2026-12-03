import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

class GuardianService {
  static String get baseUrl => '${ApiConfig.baseUrl}/guardian';

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<Map<String, String>> _headers() async {
    final token = await _getToken();

    if (token == null) {
      throw Exception('Please login again.');
    }

    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  static Future<Map<String, dynamic>> getSettings() async {
    final response = await http.get(
      Uri.parse(baseUrl),
      headers: await _headers(),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data['settings']);
    }

    throw Exception(data['message'] ?? 'Unable to load settings');
  }

  static Future<Map<String, dynamic>> updateSettings(
    Map<String, dynamic> settings,
  ) async {
    final response = await http.put(
      Uri.parse(baseUrl),
      headers: await _headers(),
      body: jsonEncode(settings),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data['settings']);
    }

    throw Exception(data['message'] ?? 'Unable to update settings');
  }

  static Future<void> createEvent({
    required String eventType,
    required String description,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/events'),
      headers: await _headers(),
      body: jsonEncode({'eventType': eventType, 'description': description}),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode != 201) {
      throw Exception(data['message'] ?? 'Unable to save Guardian event');
    }
  }

  static Future<List<Map<String, dynamic>>> getEvents() async {
    final response = await http.get(
      Uri.parse('$baseUrl/events'),
      headers: await _headers(),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(data['events']);
    }

    throw Exception(data['message'] ?? 'Unable to load Guardian events');
  }
}
