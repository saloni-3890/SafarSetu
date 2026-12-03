import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import 'notification_service.dart';

class TouristLocationService extends ChangeNotifier {
  Timer? _timer;

  bool _isSending = false;
  bool _isMonitoring = false;

  Map<String, dynamic>? _riskAssessment;
  String? _riskServiceStatus;
  DateTime? _lastUpdated;

  bool get isMonitoring => _isMonitoring;
  Map<String, dynamic>? get riskAssessment => _riskAssessment;
  String? get riskServiceStatus => _riskServiceStatus;
  DateTime? get lastUpdated => _lastUpdated;

  // ================= START MONITORING =================

  Future<void> startMonitoring() async {
    await NotificationService.instance.initialize();

    if (_isMonitoring) return;

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw Exception('Please turn on Location/GPS.');
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      throw Exception('Location permission is required.');
    }

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null || token.isEmpty) {
      throw Exception('Please login again.');
    }

    _isMonitoring = true;
    notifyListeners();

    try {
      // Send first location immediately.
      await _sendCurrentLocation(throwOnFailure: true);

      // Send location every 30 seconds.
      _timer = Timer.periodic(
        const Duration(seconds: 30),
        (_) => _sendCurrentLocation(),
      );

      debugPrint('ACTIVE SAFETY MONITORING STARTED');
    } catch (_) {
      stopMonitoring();
      rethrow;
    }
  }

  // ================= SEND LOCATION =================

  Future<void> _sendCurrentLocation({bool throwOnFailure = false}) async {
    if (!_isMonitoring || _isSending) return;

    _isSending = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null || token.isEmpty) {
        stopMonitoring();
        throw Exception('Login session expired. Please login again.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/tourist/location'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'latitude': position.latitude,
              'longitude': position.longitude,
              'accuracy': position.accuracy,
            }),
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('TOURIST LOCATION STATUS: ${response.statusCode}');

      debugPrint('TOURIST LOCATION RESPONSE: ${response.body}');

      if (response.statusCode != 201) {
        throw Exception('Location upload failed: HTTP ${response.statusCode}');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      // ================= RISK ASSESSMENT =================

      final assessment = data['riskAssessment'];

      if (assessment is Map) {
        _riskAssessment = Map<String, dynamic>.from(assessment);

        _riskServiceStatus = 'AVAILABLE';

        // ================= TOURIST NOTIFICATION =================

        final riskLevel = _riskAssessment!['riskLevel']?.toString() ?? 'NORMAL';

        final riskScore = (_riskAssessment!['riskScore'] as num?)?.toInt() ?? 0;

        final rawReasons = _riskAssessment!['reasons'];

        final List<String> reasons;

        if (rawReasons is List) {
          reasons = rawReasons.map((e) => e.toString()).toList();
        } else if (rawReasons is Map) {
          reasons = rawReasons.entries
              .map((entry) => '${entry.key}: ${entry.value}')
              .toList();
        } else if (rawReasons is String && rawReasons.isNotEmpty) {
          reasons = [rawReasons];
        } else {
          reasons = [];
        }
        await NotificationService.instance.showRiskNotification(
          level: riskLevel,
          score: riskScore,
          reasons: reasons,
        );

        debugPrint('TOURIST RISK: $riskLevel ($riskScore/100)');
      } else {
        _riskAssessment = null;

        _riskServiceStatus =
            data['mlServiceStatus']?.toString() ?? 'UNAVAILABLE';

        debugPrint('RISK ASSESSMENT NOT AVAILABLE');
      }

      _lastUpdated = DateTime.now();

      notifyListeners();
    } catch (e) {
      debugPrint('TOURIST LOCATION ERROR: $e');

      if (throwOnFailure) {
        rethrow;
      }
    } finally {
      _isSending = false;
    }
  }

  // ================= STOP MONITORING =================

  void stopMonitoring() {
    _isMonitoring = false;

    _timer?.cancel();
    _timer = null;

    notifyListeners();

    debugPrint('ACTIVE SAFETY MONITORING STOPPED');
  }

  // ================= DISPOSE =================

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;

    _isMonitoring = false;

    super.dispose();
  }
}
