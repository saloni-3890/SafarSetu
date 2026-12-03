import 'package:flutter/services.dart';

class GuardianMonitoringService {
  static const MethodChannel _channel = MethodChannel('sheshield/guardian');

  static const EventChannel _events = EventChannel('sheshield/guardian_events');

  static Stream<Map<String, dynamic>> get events {
    return _events.receiveBroadcastStream().map((event) {
      return Map<String, dynamic>.from(event as Map);
    });
  }

  static Future<bool> requestPermissions() async {
    final result = await _channel.invokeMethod<bool>('requestPermissions');
    return result ?? false;
  }

  static Future<bool> startMonitoring() async {
    final result = await _channel.invokeMethod<bool>('startMonitoring');
    return result ?? false;
  }

  static Future<void> stopMonitoring() async {
    await _channel.invokeMethod('stopMonitoring');
  }

  static Future<void> updateDetectionSettings({
    required bool voiceDetection,
    required bool phoneSnatchDetection,
  }) async {
    await _channel.invokeMethod('updateDetectionSettings', {
      'voiceDetection': voiceDetection,
      'phoneSnatchDetection': phoneSnatchDetection,
    });
  }
}
