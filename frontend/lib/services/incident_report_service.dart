import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';

class IncidentReportService {
  static String get baseUrl => '${ApiConfig.baseUrl}/incident-reports';

  static Future<Map<String, String>> _headers() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null || token.isEmpty) {
      throw Exception('Please login again.');
    }

    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  static Future<List<Map<String, dynamic>>> getReports() async {
    final response = await http.get(
      Uri.parse(baseUrl),
      headers: await _headers(),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return List<Map<String, dynamic>>.from(data['reports'] ?? []);
    }

    throw Exception(data['message'] ?? 'Unable to load incident reports.');
  }

  static Future<Map<String, dynamic>> createReport({
    required String category,
    required String incidentType,
    required String severity,
    required DateTime incidentDateTime,
    required String locationDescription,
    double? latitude,
    double? longitude,
    required String description,
    String? peopleInvolved,
    String? witnessDetails,
    required bool immediateDanger,
    required bool authorityInformed,
    String? authorityDetails,
  }) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: await _headers(),
      body: jsonEncode({
        'category': category,
        'incidentType': incidentType,
        'severity': severity,
        'incidentDateTime': incidentDateTime.toIso8601String(),
        'locationDescription': locationDescription,
        'latitude': latitude,
        'longitude': longitude,
        'description': description,
        'peopleInvolved': peopleInvolved,
        'witnessDetails': witnessDetails,
        'immediateDanger': immediateDanger,
        'authorityInformed': authorityInformed,
        'authorityDetails': authorityDetails,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 201 && data['success'] == true) {
      return Map<String, dynamic>.from(data['report']);
    }

    throw Exception(data['message'] ?? 'Unable to submit incident report.');
  }
}
