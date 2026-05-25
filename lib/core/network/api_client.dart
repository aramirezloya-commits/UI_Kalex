import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';

class ApiClient {
  ApiClient({AppConfig? appConfig, http.Client? httpClient, Duration? timeout})
    : _appConfig = appConfig ?? AppConfig(),
      _httpClient = httpClient ?? http.Client(),
      _timeout = timeout ?? const Duration(seconds: 15);

  final AppConfig _appConfig;
  final http.Client _httpClient;
  final Duration _timeout;

  Future<Map<String, dynamic>> get(String endpoint) async {
    return _request(method: 'GET', endpoint: endpoint);
  }

  Future<Map<String, dynamic>> post(
    String endpoint,
    Map<String, dynamic> data,
  ) async {
    return _request(method: 'POST', endpoint: endpoint, data: data);
  }

  Future<Map<String, dynamic>> _request({
    required String method,
    required String endpoint,
    Map<String, dynamic>? data,
  }) async {
    final uri = await _buildUri(endpoint);

    if (uri == null) {
      return _errorResponse('La URL de API no esta configurada.');
    }

    try {
      final response = await _sendRequest(method, uri, data).timeout(_timeout);
      return _formatResponse(response);
    } on TimeoutException {
      return _errorResponse('La solicitud excedio el tiempo de espera.');
    } on http.ClientException catch (error) {
      return _errorResponse('Error de conexion: ${error.message}');
    } on FormatException {
      return _errorResponse(
        'La respuesta del servidor no tiene un formato valido.',
      );
    } catch (error) {
      return _errorResponse('Error inesperado: $error');
    }
  }

  Future<http.Response> _sendRequest(
    String method,
    Uri uri,
    Map<String, dynamic>? data,
  ) {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    if (method == 'POST') {
      return _httpClient.post(
        uri,
        headers: headers,
        body: jsonEncode(data ?? <String, dynamic>{}),
      );
    }

    return _httpClient.get(uri, headers: headers);
  }

  Future<Uri?> _buildUri(String endpoint) async {
    final apiUrl = await _appConfig.obtenerApiUrl();

    if (apiUrl.isEmpty) {
      return null;
    }

    final base = apiUrl.endsWith('/') ? apiUrl : '$apiUrl/';
    final path = endpoint.startsWith('/') ? endpoint.substring(1) : endpoint;

    return Uri.tryParse('$base$path');
  }

  Map<String, dynamic> _formatResponse(http.Response response) {
    final decodedBody = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body);

    return <String, dynamic>{
      'ok': response.statusCode >= 200 && response.statusCode < 300,
      'statusCode': response.statusCode,
      'data': decodedBody,
      'error': response.statusCode >= 200 && response.statusCode < 300
          ? null
          : 'Respuesta no exitosa del servidor.',
    };
  }

  Map<String, dynamic> _errorResponse(String message) {
    return <String, dynamic>{
      'ok': false,
      'statusCode': null,
      'data': null,
      'error': message,
    };
  }
}
