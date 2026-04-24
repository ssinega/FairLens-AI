import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import '../core/constants.dart';

class BackendService {
  final String _base = AppConstants.backendUrl;

  // ─── Analyze Dataset ─────────────────────────────────────────────────────
  Future<Map<String, dynamic>> analyzeDataset({
    required String auditId,
    required String userId,
    required String csvBase64,
    required String targetColumn,
    required List<String> sensitiveColumns,
    required String datasetName,
    required String industryTemplate,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_base/api/analyze'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'auditId':          auditId,
          'userId':           userId,
          'csvBase64':        csvBase64,
          'targetColumn':     targetColumn,
          'sensitiveColumns': sensitiveColumns,
          'datasetName':      datasetName,
          'industryTemplate': industryTemplate,
        }),
      ).timeout(const Duration(minutes: 5));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      throw Exception('Analysis failed [${response.statusCode}]: ${response.body}');
    } on TimeoutException {
      throw Exception('Analysis timed out. The dataset may be too large.');
    } on Exception catch (e) {
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        throw Exception('Backend server not running. Start with: node index.js in the server/ folder.');
      }
      rethrow;
    }
  }

  // ─── Apply Fix ───────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> applyFix({
    required String auditId,
    required String userId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_base/api/apply-fix'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'auditId': auditId, 'userId': userId}),
      ).timeout(const Duration(minutes: 3));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      throw Exception('Fix failed [${response.statusCode}]: ${response.body}');
    } on Exception catch (e) {
      if (e.toString().contains('Connection refused')) {
        throw Exception('Backend server not running. Start with: node index.js');
      }
      rethrow;
    }
  }

  // ─── Realtime Check ──────────────────────────────────────────────────────
  Future<Map<String, dynamic>> realtimeCheck({
    required String predictionJson,
    required String sensitiveAttributesJson,
    required String userId,
  }) async {
    try {
      // Parse the JSON strings into maps
      Map<String, dynamic> prediction;
      Map<String, dynamic> sensitiveAttributes;
      try {
        prediction = jsonDecode(predictionJson) as Map<String, dynamic>;
        sensitiveAttributes = jsonDecode(sensitiveAttributesJson) as Map<String, dynamic>;
      } catch (_) {
        throw Exception('Invalid JSON format. Please check your input.');
      }

      final response = await http.post(
        Uri.parse('$_base/api/realtime-check'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'prediction':          prediction,
          'sensitiveAttributes': sensitiveAttributes,
          'userId':              userId,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      throw Exception('Check failed [${response.statusCode}]: ${response.body}');
    } on Exception catch (e) {
      if (e.toString().contains('Connection refused')) {
        throw Exception('Backend server not running. Start with: node index.js');
      }
      rethrow;
    }
  }

  // ─── AI Chat ─────────────────────────────────────────────────────────────
  Future<String> chat({
    required String message,
    required List<Map<String, String>> conversationHistory,
    Map<String, dynamic>? auditContext,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_base/api/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'message':             message,
          'conversationHistory': conversationHistory,
          'auditContext':        auditContext,
        }),
      ).timeout(const Duration(seconds: 45));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['response'] as String? ?? 'No response from AI.';
      }
      throw Exception('Chat failed [${response.statusCode}]: ${response.body}');
    } on Exception catch (e) {
      if (e.toString().contains('Connection refused')) {
        throw Exception('Backend server not running. Start with: node index.js');
      }
      rethrow;
    }
  }

  // ─── Enterprise Key Generation ───────────────────────────────────────────
  Future<String> generateEnterpriseKey(String userId) async {
    try {
      final response = await http.post(
        Uri.parse('$_base/api/enterprise/generate-key'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'userId': userId}),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['apiKey'] as String? ?? '';
      }
      throw Exception('Key generation failed: ${response.body}');
    } on Exception catch (e) {
      if (e.toString().contains('Connection refused')) {
        throw Exception('Backend server not running. Start with: node index.js');
      }
      rethrow;
    }
  }

  // ─── Health Check ────────────────────────────────────────────────────────
  Future<bool> healthCheck() async {
    try {
      final response = await http
          .get(Uri.parse('$_base/api/health'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
