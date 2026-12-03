import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

class RideSafetyService {
  static const String baseUrl = ApiConfig.baseUrl;

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<Map<String, String>> _headers() async {
    final token = await _getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Please login again.');
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  static Future<Map<String, dynamic>> startRide({
    required String destination,
    required String driverName,
    required String vehicleNumber,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/rides/start'),
      headers: await _headers(),
      body: jsonEncode({
        'destination': destination,
        'driverName': driverName,
        'vehicleNumber': vehicleNumber,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 201) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(data['message'] ?? 'Unable to start ride.');
  }

  static Future<Map<String, dynamic>?> getActiveRide() async {
    final response = await http.get(
      Uri.parse('$baseUrl/rides/active'),
      headers: await _headers(),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data['ride'] == null
          ? null
          : Map<String, dynamic>.from(data['ride']);
    }

    throw Exception(data['message'] ?? 'Unable to fetch active ride.');
  }

  static Future<void> updateLocation({
    required int rideId,
    required double latitude,
    required double longitude,
  }) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/rides/$rideId/location'),
      headers: await _headers(),
      body: jsonEncode({'latitude': latitude, 'longitude': longitude}),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode != 200) {
      throw Exception(data['message'] ?? 'Location update failed.');
    }
  }

  static Future<void> endRide({
    required int rideId,
    String status = 'COMPLETED',
  }) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/rides/$rideId/end'),
      headers: await _headers(),
      body: jsonEncode({'status': status}),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode != 200) {
      throw Exception(data['message'] ?? 'Unable to end ride.');
    }
  }

  static Future<List<dynamic>> getRideHistory() async {
    final response = await http.get(
      Uri.parse('$baseUrl/rides/history'),
      headers: await _headers(),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return List<dynamic>.from(data['rides'] ?? []);
    }

    throw Exception(data['message'] ?? 'Unable to fetch ride history.');
  }
}
