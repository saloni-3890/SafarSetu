import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

class SmsService {
  static const MethodChannel _channel = MethodChannel('sheshield/sms');

  Future<bool> requestPermission() async {
    try {
      final result = await _channel.invokeMethod<bool>('requestSmsPermission');
      return result ?? false;
    } catch (e) {
      debugPrint("SMS permission error: $e");
      return false;
    }
  }

  Future<bool> _sendSms({
    required String phone,
    required String message,
  }) async {
    try {
      final result = await _channel.invokeMethod<bool>('sendSms', {
        'phone': phone,
        'message': message,
      });
      return result ?? false;
    } catch (e) {
      debugPrint("SMS sending error: $e");
      return false;
    }
  }

  // SOS SMS
  Future<bool> sendSosSms({
    required String phone,
    required double latitude,
    required double longitude,
  }) async {
    return _sendSms(
      phone: phone,
      message:
          "🚨 SOS ALERT!\n"
          "I need help. My current location is:\n"
          "https://maps.google.com/?q=$latitude,$longitude",
    );
  }

  // Safe Journey Missed SMS
  Future<bool> sendJourneyMissedSms({
    required String phone,
    required String destination,
    required String expectedArrival,
  }) async {
    return _sendSms(
      phone: phone,
      message:
          "⚠️ SAFE JOURNEY ALERT!\n"
          "The person you are an emergency contact for "
          "has not checked in after their expected arrival time.\n"
          "Destination: $destination\n"
          "Expected Arrival: $expectedArrival\n"
          "Please try contacting them immediately.",
    );
  }

  // RIDE STARTED SMS
  Future<bool> sendRideStartedSms({
    required String phone,
    required String destination,
    required String driverName,
    required String vehicleNumber,
    required double latitude,
    required double longitude,
  }) async {
    return _sendSms(
      phone: phone,
      message:
          "🚗 SAFARSETU - RIDE STARTED\n"
          "A safe ride has started.\n"
          "Destination: $destination\n"
          "Driver: $driverName\n"
          "Vehicle: $vehicleNumber\n"
          "Current Location:\n"
          "https://maps.google.com/?q=$latitude,$longitude\n"
          "Stay connected with the traveller.",
    );
  }

  // RIDE LOCATION UPDATE SMS
  Future<bool> sendRideLocationSms({
    required String phone,
    required double latitude,
    required double longitude,
  }) async {
    return _sendSms(
      phone: phone,
      message:
          "📍 SAFARSETU - RIDE LOCATION UPDATE\n"
          "The traveller's latest location:\n"
          "https://maps.google.com/?q=$latitude,$longitude",
    );
  }

  // RIDE COMPLETED SMS
  Future<bool> sendRideEndedSms({
    required String phone,
    required String destination,
  }) async {
    return _sendSms(
      phone: phone,
      message:
          "✅ SAFARSETU - RIDE COMPLETED\n"
          "The traveller has completed their ride safely.\n"
          "Destination: $destination",
    );
  }
}
