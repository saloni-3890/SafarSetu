import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../config/api_config.dart';

class AuthService {
  // ================= REGISTER =================

  Future<Map<String, dynamic>> register(
    String name,
    String email,
    String password,
    String phone,
    String role,
  ) async {
    try {
      final response = await http.post(
        Uri.parse("${ApiConfig.baseUrl}/auth/register"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "name": name,
          "email": email,
          "password": password,
          "phone": phone,
          "role": role,
        }),
      );

      final data = jsonDecode(response.body);

      return {
        "success": response.statusCode == 201,
        "message": data["message"] ?? "Registration failed",
      };
    } catch (e) {
      debugPrint("Registration error: $e");

      return {"success": false, "message": "Unable to connect to server"};
    }
  }

  // ================= LOGIN =================

  Future<bool> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse("${ApiConfig.baseUrl}/auth/login"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"email": email, "password": password}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final token = data["token"];
        final user = data["user"];

        if (token == null || user == null || user["role"] == null) {
          debugPrint("Login error: Token or user role missing");
          return false;
        }

        final prefs = await SharedPreferences.getInstance();

        // Save authentication token
        await prefs.setString("token", token);

        // Save user role
        await prefs.setString("role", user["role"].toString().toUpperCase());

        // Save user details
        await prefs.setString("userName", user["name"]?.toString() ?? "");

        await prefs.setString("userId", user["id"].toString());

        debugPrint("LOGIN SUCCESS");
        debugPrint("USER ROLE: ${user["role"]}");

        // Register FCM token after successful login
        try {
          final fcmToken = await FirebaseMessaging.instance.getToken();

          if (fcmToken != null && fcmToken.isNotEmpty) {
            final saved = await saveFcmToken(fcmToken);
            debugPrint("FCM TOKEN SAVED: $saved");
          } else {
            debugPrint("FCM TOKEN NOT AVAILABLE");
          }

          // Keep backend token updated whenever Firebase refreshes it.
          FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
            await saveFcmToken(newToken);
          });
        } catch (e) {
          debugPrint("FCM registration error: $e");
        }

        // Login should succeed even if FCM registration fails.
        return true;
      }

      debugPrint("LOGIN FAILED: ${response.body}");
      return false;
    } catch (e) {
      debugPrint("Login error: $e");
      return false;
    }
  }

  // ================= GET USER ROLE =================

  Future<String> getUserRole() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString("role") ?? "USER";
  }

  // ================= GET USER NAME =================

  Future<String> getUserName() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString("userName") ?? "";
  }

  // ================= SOS ALERT =================

  Future<bool> createSosAlert(double latitude, double longitude) async {
    try {
      debugPrint("SOS API: Request started");
      debugPrint("SOS API: Latitude = $latitude");
      debugPrint("SOS API: Longitude = $longitude");

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");

      if (token == null) {
        debugPrint("SOS API: JWT token NOT FOUND");
        return false;
      }

      debugPrint("SOS API: JWT token found");
      debugPrint("SOS API: Sending request to ${ApiConfig.baseUrl}/sos");

      final response = await http
          .post(
            Uri.parse("${ApiConfig.baseUrl}/sos"),
            headers: {
              "Content-Type": "application/json",
              "Authorization": "Bearer $token",
            },
            body: jsonEncode({"latitude": latitude, "longitude": longitude}),
          )
          .timeout(const Duration(seconds: 15));

      debugPrint("SOS API: Response status = ${response.statusCode}");
      debugPrint("SOS API: Response body = ${response.body}");

      return response.statusCode == 201;
    } catch (e) {
      debugPrint("SOS API ERROR: $e");
      return false;
    }
  }

  // ================= SAVE FCM TOKEN =================

  Future<bool> saveFcmToken(String fcmToken) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");

      if (token == null) {
        debugPrint("FCM: JWT token not found");
        return false;
      }

      final response = await http.post(
        Uri.parse("${ApiConfig.baseUrl}/auth/fcm-token"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({"fcmToken": fcmToken}),
      );

      debugPrint("FCM SAVE STATUS: ${response.statusCode}");
      debugPrint("FCM SAVE RESPONSE: ${response.body}");

      return response.statusCode == 200;
    } catch (e) {
      debugPrint("FCM SAVE ERROR: $e");
      return false;
    }
  }

  // ================= LOGOUT =================

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove("token");
    await prefs.remove("role");
    await prefs.remove("userName");
    await prefs.remove("userId");
  }
}
