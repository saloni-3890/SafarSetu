import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';

class SafeJourneyService {
  static const String baseUrl = ApiConfig.baseUrl;

  // Get authentication token
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  // Common headers for authenticated API requests
  static Future<Map<String, String>> _getHeaders({bool json = false}) async {
    final token = await _getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Please login to continue.');
    }

    return {
      if (json) 'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // Start a new safe journey
  static Future<Map<String, dynamic>> startJourney({
    required String destination,
    required DateTime expectedArrival,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/safe-journey/start'),
      headers: await _getHeaders(json: true),
      body: jsonEncode({
        'destination': destination,
        'expectedArrival': expectedArrival.toIso8601String(),
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 201) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(data['message'] ?? 'Failed to start journey');
  }

  // Get active journey
  static Future<Map<String, dynamic>?> getActiveJourney() async {
    final response = await http.get(
      Uri.parse('$baseUrl/safe-journey/active'),
      headers: await _getHeaders(),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      if (data['journey'] == null) return null;

      return Map<String, dynamic>.from(data['journey']);
    }

    throw Exception(data['message'] ?? 'Failed to get active journey');
  }

  // Check-in
  static Future<Map<String, dynamic>> checkIn() async {
    final response = await http.post(
      Uri.parse('$baseUrl/safe-journey/check-in'),
      headers: await _getHeaders(),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(data['message'] ?? 'Check-in failed');
  }

  // Complete journey
  static Future<Map<String, dynamic>> completeJourney() async {
    final response = await http.post(
      Uri.parse('$baseUrl/safe-journey/complete'),
      headers: await _getHeaders(),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(data['message'] ?? 'Failed to complete journey');
  }

  // Cancel journey
  static Future<Map<String, dynamic>> cancelJourney() async {
    final response = await http.post(
      Uri.parse('$baseUrl/safe-journey/cancel'),
      headers: await _getHeaders(),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(data['message'] ?? 'Failed to cancel journey');
  }

  // Get pending missed journey alerts
  static Future<Map<String, dynamic>> getPendingMissedAlerts() async {
    final response = await http.get(
      Uri.parse('$baseUrl/safe-journey/missed-alerts'),
      headers: await _getHeaders(),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(data['message'] ?? 'Failed to get missed alerts');
  }

  // Mark missed journey alert as sent
  static Future<bool> markMissedAlertSent(int journeyId) async {
    final response = await http.post(
      Uri.parse('$baseUrl/safe-journey/$journeyId/alert-sent'),
      headers: await _getHeaders(),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return true;
    }

    throw Exception(data['message'] ?? 'Failed to mark alert as sent');
  }
}
