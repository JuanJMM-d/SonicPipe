import 'dart:convert';
import 'package:http/http.dart' as http;

class NavidromeNativeClient {
  final String baseUrl;
  final String username;
  final String password;

  String? _jwtToken;

  NavidromeNativeClient({
    required this.baseUrl,
    required this.username,
    required this.password,
  });

  String get _cleanBaseUrl => baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;

  Future<Map<String, dynamic>> authenticate() async {
    final url = Uri.parse('$_cleanBaseUrl/api/auth/login');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'username': username, 'password': password}),
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      _jwtToken = data['token'];
      return data;
    } else {
      throw Exception('Error de autenticación Navidrome: ${response.body}');
    }
  }

  Future<dynamic> _request(
      String method,
      String endpoint, {
        Map<String, String>? pathParams,
        Map<String, dynamic>? body,
        Map<String, dynamic>? queryParams,
      }) async {
    if (_jwtToken == null) await authenticate();

    // Reemplazar parámetros en ruta (ej: :id)
    String finalPath = endpoint;
    pathParams?.forEach((key, value) {
      finalPath = finalPath.replaceAll(':$key', value);
    });

    final uri = Uri.parse('$_cleanBaseUrl/api/$finalPath').replace(
      queryParameters: queryParams?.map((key, value) => MapEntry(key, value.toString())),
    );

    final response = await http.get( // Ejemplo para GET, puedes expandir a otros métodos
      uri,
      headers: {
        'Content-Type': 'application/json',
        'x-nd-authorization': 'Bearer $_jwtToken',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else if (response.statusCode == 401) {
      _jwtToken = null; // Reset para re-autenticar en el próximo intento
      throw Exception('Sesión expirada');
    } else {
      throw Exception('Error en API Nativa: ${response.body}');
    }
  }

  Future<dynamic> get(String endpoint, {Map<String, String>? pathParams, Map<String, dynamic>? queryParams}) =>
      _request('GET', endpoint, pathParams: pathParams, queryParams: queryParams);
}