
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

class DigitalIDService {
  Future<Map<String, dynamic>> createOrGetDigitalID() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null || token.isEmpty) {
        return {
          'success': false,
          'message': 'Please login again.',
        };
      }

      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/tourist/digital-id'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 30));

      final data = jsonDecode(response.body);

      if ((response.statusCode == 201 || response.statusCode == 409) &&
          data['digitalID'] != null) {
        return {
          'success': true,
          'message': data['message'] ?? 'Digital ID loaded successfully',
          'digitalID': data['digitalID'],
          'alreadyExists': response.statusCode == 409,
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Unable to create Digital ID',
      };
    } catch (e) {
      debugPrint('Digital ID error: $e');
      return {
        'success': false,
        'message': 'Unable to connect to server: $e',
      };
    }
  }

  Future<Map<String, dynamic>> verifyDigitalID(String idNumber) async {
    try {
      final response = await http
          .get(
            Uri.parse(
              '${ApiConfig.baseUrl}/digital-id/verify/${Uri.encodeComponent(idNumber.trim())}',
            ),
          )
          .timeout(const Duration(seconds: 30));

      final data = jsonDecode(response.body);

      return {
        ...data,
        'httpStatus': response.statusCode,
      };
    } catch (e) {
      debugPrint('Digital ID verification error: $e');
      return {
        'success': false,
        'valid': false,
        'message': 'Unable to connect to verification server.',
      };
    }
  }
}
