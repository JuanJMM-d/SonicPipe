import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

class SubsonicClient {
  final String baseUrl;
  final String username;
  final String password;
  final String version;
  final String clientName;

  SubsonicClient({
    required this.baseUrl,
    required this.username,
    required this.password,
    this.version = '1.16.1', // Equivalente a la versión que usa Feishin (ellos usan 1.13.0, Navidrome soporta 1.16.1)
    this.clientName = 'SonicPipe', // Aquí tu app se identifica ante el servidor
  });

  String _generateSalt() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final random = Random();
    return String.fromCharCodes(Iterable.generate(
      6, (_) => chars.codeUnitAt(random.nextInt(chars.length)),
    ));
  }

  String _generateToken(String salt) {
    final bytes = utf8.encode(password + salt);
    return md5.convert(bytes).toString();
  }

  /// Equivalente al `authParams` de Feishin
  Map<String, String> _getAuthParams() {
    final salt = _generateSalt();
    final token = _generateToken(salt);
    return {
      'u': username,
      't': token,
      's': salt,
      'v': version,
      'c': clientName,
      'f': 'json', // Siempre pedimos JSON
    };
  }

  /// Replica el `qs.stringify(params, { arrayFormat: 'repeat' })` de Feishin
  /// Esto es CRÍTICO para que Navidrome entienda listas de IDs (ej: id=1&id=2&id=3)
  String _buildQueryString(Map<String, dynamic> params) {
    final List<String> queryParts = [];
    params.forEach((key, value) {
      if (value is List) {
        for (var item in value) {
          queryParts.add('${Uri.encodeQueryComponent(key)}=${Uri.encodeQueryComponent(item.toString())}');
        }
      } else if (value != null) {
        queryParts.add('${Uri.encodeQueryComponent(key)}=${Uri.encodeQueryComponent(value.toString())}');
      }
    });
    return queryParts.join('&');
  }

  /// Construye la URL completa. Expuesto para las portadas (CoverArt) y Streaming.
  String buildUrl(String endpoint, [Map<String, dynamic>? queryParams]) {
    final cleanBaseUrl = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final allParams = {
      ..._getAuthParams(),
      if (queryParams != null) ...queryParams,
    };

    final queryString = _buildQueryString(allParams);
    return '$cleanBaseUrl/rest/$endpoint.view?$queryString';
  }

  /// El Motor Central de Peticiones (Equivalente al `api` dentro del `initClient` de Feishin)
  Future<Map<String, dynamic>> _request(
      String endpoint, {
        Map<String, dynamic>? queryParams,
        Map<String, dynamic>? body,
        bool isPost = false,
        bool silent = false, // Replica el flag 'silent' de Feishin para no lanzar excepciones crudas
      }) async {
    final cleanBaseUrl = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final allParams = {
      ..._getAuthParams(),
      if (queryParams != null) ...queryParams,
    };

    http.Response response;

    try {
      if (isPost) {
        // Feishin soporta OS_FORM_POST para seguridad. Lo aplicamos aquí.
        final url = Uri.parse('$cleanBaseUrl/rest/$endpoint.view');
        response = await http.post(
          url,
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: _buildQueryString(allParams),
        );
      } else {
        // GET estándar de Subsonic
        final url = Uri.parse('$cleanBaseUrl/rest/$endpoint.view?${_buildQueryString(allParams)}');
        response = await http.get(url);
      }

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final subsonicResponse = jsonResponse['subsonic-response'];

        if (subsonicResponse['status'] == 'ok') {
          return subsonicResponse;
        } else {
          // Si es silent, devolvemos el error amablemente. Si no, lanzamos excepción.
          if (silent) {
            return subsonicResponse;
          }
          final error = subsonicResponse['error'];
          throw Exception('API Error [${error['code']}]: ${error['message']}');
        }
      } else {
        throw Exception('HTTP Error: ${response.statusCode}');
      }
    } catch (e) {
      if (silent) return {'status': 'failed', 'error': e.toString()};
      throw Exception('Network Request Failed: $e');
    }
  }

  // --- MÉTODOS PÚBLICOS EXPORTADOS ---

  Future<Map<String, dynamic>> get(String endpoint, [Map<String, dynamic>? queryParams]) {
    return _request(endpoint, queryParams: queryParams, isPost: false);
  }

  Future<Map<String, dynamic>> post(String endpoint, [Map<String, dynamic>? queryParams]) {
    return _request(endpoint, queryParams: queryParams, isPost: true);
  }

  Future<Map<String, dynamic>> silentGet(String endpoint, [Map<String, dynamic>? queryParams]) {
    return _request(endpoint, queryParams: queryParams, isPost: false, silent: true);
  }
}