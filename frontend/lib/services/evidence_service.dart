import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';

import '../config/api_config.dart';

class EvidenceService {
  static String get baseUrl => '${ApiConfig.baseUrl}/evidence';

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<Map<String, dynamic>> getEvidence() async {
    final token = await _getToken();

    final response = await http.get(
      Uri.parse(baseUrl),
      headers: {'Authorization': 'Bearer $token'},
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(data['message'] ?? 'Could not load evidence');
  }

  static Future<void> uploadEvidence(File file) async {
    final token = await _getToken();

    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/upload'));

    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('file', file.path));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    final data = jsonDecode(response.body);

    if (response.statusCode != 201) {
      throw Exception(data['message'] ?? 'Upload failed');
    }
  }

  static Future<void> deleteEvidence(String id) async {
    final token = await _getToken();

    final response = await http.delete(
      Uri.parse('$baseUrl/$id'),
      headers: {'Authorization': 'Bearer $token'},
    );

    final data = jsonDecode(response.body);

    if (response.statusCode != 200) {
      throw Exception(data['message'] ?? 'Delete failed');
    }
  }

  static Future<void> downloadEvidence(String id, String fileName) async {
    final token = await _getToken();

    final response = await http.get(
      Uri.parse('$baseUrl/$id/download'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode != 200) {
      throw Exception('Could not download evidence');
    }

    final directory = await getTemporaryDirectory();
    final safeName = fileName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');

    final file = File('${directory.path}/$safeName');
    await file.writeAsBytes(response.bodyBytes);

    await OpenFilex.open(file.path);
  }
}
