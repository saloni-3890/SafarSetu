import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';

class AuthorityService {
  static String get baseUrl => ApiConfig.baseUrl;

  static Future<String> _token() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null || token.trim().isEmpty) {
      throw Exception('Session expired. Please login again.');
    }

    return token;
  }

  static Future<Map<String, String>> _headers({bool json = false}) async {
    final token = await _token();
    return {
      'Authorization': 'Bearer $token',
      if (json) 'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
  }

  static Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> data = {};

    if (response.body.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          data = decoded;
        }
      } on FormatException {
        throw Exception(
          'Invalid server response (${response.statusCode}). Please try again.',
        );
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        data['message']?.toString() ??
            'Request failed with status ${response.statusCode}.',
      );
    }

    return data;
  }

  static Future<Map<String, dynamic>> _get(String path) async {
    final response = await http.get(
      Uri.parse('$baseUrl$path'),
      headers: await _headers(),
    );
    return _decode(response);
  }

  static Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: await _headers(json: true),
      body: jsonEncode(body),
    );
    return _decode(response);
  }

  static Future<Map<String, dynamic>> _patch(
    String path,
    Map<String, dynamic> body,
  ) async {
    final response = await http.patch(
      Uri.parse('$baseUrl$path'),
      headers: await _headers(json: true),
      body: jsonEncode(body),
    );
    return _decode(response);
  }

  static Future<Map<String, dynamic>> getDashboard() =>
      _get('/authority/dashboard');

  static Future<Map<String, dynamic>> getTourists() =>
      _get('/authority/tourists');

  static Future<Map<String, dynamic>> getIncidents() =>
      _get('/authority/incidents');

  static Future<Map<String, dynamic>> getZones() => _get('/authority/zones');

  static Future<Map<String, dynamic>> getDigitalIDs() =>
      _get('/authority/digital-ids');

  static Future<Map<String, dynamic>> updateIncidentStatus(
    int id,
    String status,
  ) => _patch('/authority/incidents/$id/status', {'status': status});

  static Future<Map<String, dynamic>> verifyDigitalID(int id, String status) {
    if (status != 'VERIFIED' && status != 'REJECTED') {
      throw ArgumentError.value(
        status,
        'status',
        'Status must be VERIFIED or REJECTED.',
      );
    }

    return _patch('/authority/digital-ids/$id/verify', {'status': status});
  }

  static Future<Map<String, dynamic>> revokeDigitalID(int id) =>
      _patch('/authority/digital-ids/$id/revoke', {});

  static Future<Map<String, dynamic>> createZone({
    required String name,
    required String type,
    required double latitude,
    required double longitude,
    required double radius,
    String? description,
  }) => _post('/authority/zones', {
    'name': name,
    'type': type,
    'latitude': latitude,
    'longitude': longitude,
    'radius': radius,
    'description': description,
  });
  // ================= AI RISK DETECTION =================

  static Future<Map<String, dynamic>> getRiskAlerts() =>
      _get('/authority/risk-alerts');

  static Future<Map<String, dynamic>> updateRiskAlertStatus(
    int id,
    String status,
  ) {
    if (status != 'ACKNOWLEDGED' && status != 'RESOLVED') {
      throw ArgumentError('Invalid risk alert status.');
    }

    return _patch('/authority/risk-alerts/$id/status', {'status': status});
  }

  static Future<Map<String, dynamic>> getTouristRiskHistory(int userId) =>
      _get('/authority/risk-history/$userId');
  static Future<Map<String, dynamic>> getRiskHeatmap() async {
    return await _get('/authority/risk-heatmap');
  }
}
