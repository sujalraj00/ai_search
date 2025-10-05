import 'dart:convert';
import 'package:http/http.dart' as http;

class BrowserAgentService {
  static const String _baseUrl = 'http://localhost:8000';

  /// Execute a browser automation task
  Future<BrowserAgentResponse> executeTask(String task) async {
    try {
      print('Making request to: $_baseUrl/browser-agent');
      print('Task: $task');

      final response = await http.post(
        Uri.parse('$_baseUrl/browser-agent'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'query': task}),
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return BrowserAgentResponse.fromJson(data);
      } else {
        return BrowserAgentResponse(
          success: false,
          error: 'HTTP ${response.statusCode}: ${response.body}',
          result: null,
          task: task,
        );
      }
    } catch (e) {
      print('Error in executeTask: $e');
      return BrowserAgentResponse(
        success: false,
        error: 'Network error: $e',
        result: null,
        task: task,
      );
    }
  }

  /// Check if the browser agent service is available
  Future<bool> isAvailable() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/health'),
        headers: {'Content-Type': 'application/json'},
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Test the browser agent connection
  Future<String> testConnection() async {
    try {
      print('Testing connection to: $_baseUrl/test-browser-agent');
      final response = await http.get(
        Uri.parse('$_baseUrl/test-browser-agent'),
        headers: {'Content-Type': 'application/json'},
      );

      print('Test response status: ${response.statusCode}');
      print('Test response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['message'] ?? 'Connection successful';
      } else {
        return 'Connection failed: HTTP ${response.statusCode}';
      }
    } catch (e) {
      print('Test connection error: $e');
      return 'Connection error: $e';
    }
  }
}

class BrowserAgentResponse {
  final bool success;
  final String? error;
  final String? result;
  final String task;

  BrowserAgentResponse({
    required this.success,
    this.error,
    this.result,
    required this.task,
  });

  factory BrowserAgentResponse.fromJson(Map<String, dynamic> json) {
    return BrowserAgentResponse(
      success: json['success'] ?? false,
      error: json['error'],
      result: json['result'],
      task: json['task'] ?? '',
    );
  }

  @override
  String toString() {
    if (success) {
      return result ?? 'Task completed successfully';
    } else {
      return 'Error: ${error ?? 'Unknown error'}';
    }
  }
}
