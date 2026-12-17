import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  Uri _uri(String path, [Map<String, String>? query]) {
    if (!ApiConfig.isConfigured) {
      throw ApiException('عنوان الخادم غير مضبوط في إعدادات التطبيق.');
    }
    final base = ApiConfig.baseUrl.endsWith('/')
        ? ApiConfig.baseUrl.substring(0, ApiConfig.baseUrl.length - 1)
        : ApiConfig.baseUrl;
    return Uri.parse('$base$path').replace(queryParameters: query);
  }

  Map<String, String> _headers(String? token) => {
    'Accept': 'application/json',
    if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
  };

  Future<dynamic> get(String path, {Map<String, String>? query, String? token}) async {
    final response = await _client.get(_uri(path, query), headers: _headers(token))
        .timeout(const Duration(seconds: 15));
    return _decode(response);
  }

  Future<dynamic> post(String path, Map<String, dynamic> body, {String? token}) async {
    final response = await _client.post(
      _uri(path),
      headers: {..._headers(token), 'Content-Type': 'application/json'},
      body: jsonEncode(body),
    ).timeout(const Duration(seconds: 20));
    return _decode(response);
  }

  Future<dynamic> uploadFile(String path, File file, {required String fieldName, String? token}) async {
    final request = http.MultipartRequest('POST', _uri(path));
    request.headers.addAll(_headers(token));
    request.files.add(await http.MultipartFile.fromPath(fieldName, file.path));
    final streamed = await _client.send(request).timeout(const Duration(seconds: 30));
    final response = await http.Response.fromStream(streamed);
    return _decode(response);
  }

  dynamic _decode(http.Response response) {
    dynamic payload;
    try {
      payload = response.body.isEmpty ? null : jsonDecode(response.body);
    } catch (_) {
      payload = response.body;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'تعذر تنفيذ الطلب. حاول مرة أخرى.';
      if (payload is Map) {
        final raw = payload['message'];
        if (raw is String) message = raw;
        if (raw is List) message = raw.join('\n');
      }
      throw ApiException(message, statusCode: response.statusCode);
    }
    return payload;
  }

  void close() => _client.close();
}
