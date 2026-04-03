import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

// -----------------------------------------------------------------------------
// Basado en <xs:complexType name="Error"> del XSD 1.16.1
// -----------------------------------------------------------------------------
class SubsonicException implements Exception {
  final int code;
  final String message;

  SubsonicException(this.code, this.message);

  @override
  String toString() => 'Subsonic API Error [$code]: $message';
}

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
    this.version = '1.16.1', // Versión exacta del XSD
    this.clientName = 'SonicPipe',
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

  Map<String, String> _getAuthParams() {
    final salt = _generateSalt();
    final token = _generateToken(salt);
    return {
      'u': username,
      't': token,
      's': salt,
      'v': version,
      'c': clientName,
      'f': 'json',
    };
  }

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

  String buildUrl(String endpoint, [Map<String, dynamic>? queryParams]) {
    final cleanBaseUrl = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final allParams = {
      ..._getAuthParams(),
      if (queryParams != null) ...queryParams,
    };

    final queryString = _buildQueryString(allParams);
    return '$cleanBaseUrl/rest/$endpoint.view?$queryString';
  }

  Future<Map<String, dynamic>> _request(
      String endpoint, {
        Map<String, dynamic>? queryParams,
        Map<String, dynamic>? body,
        bool isPost = false,
        bool silent = false,
      }) async {
    final cleanBaseUrl = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final allParams = {
      ..._getAuthParams(),
      if (queryParams != null) ...queryParams,
    };

    http.Response response;

    try {
      if (isPost) {
        final url = Uri.parse('$cleanBaseUrl/rest/$endpoint.view');
        response = await http.post(
          url,
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: _buildQueryString(allParams),
        );
      } else {
        final url = Uri.parse('$cleanBaseUrl/rest/$endpoint.view?${_buildQueryString(allParams)}');
        response = await http.get(url);
      }

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final subsonicResponse = jsonResponse['subsonic-response'];

        // Basado en <xs:simpleType name="ResponseStatus">
        if (subsonicResponse['status'] == 'ok') {
          return subsonicResponse;
        } else {
          if (silent) {
            return subsonicResponse;
          }
          // Extraemos el error estructurado según el XSD
          final error = subsonicResponse['error'];
          throw SubsonicException(error['code'], error['message']);
        }
      } else {
        throw Exception('HTTP Error: ${response.statusCode}');
      }
    } catch (e) {
      if (silent) return {'status': 'failed', 'error': {'code': -1, 'message': e.toString()}};
      // Relanzamos la excepción limpia
      rethrow;
    }
  }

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