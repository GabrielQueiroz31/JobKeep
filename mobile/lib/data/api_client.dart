import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models.dart';

const configuredApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:3001/api',
);
final apiBaseUrl = configuredApiBaseUrl.endsWith('/')
    ? configuredApiBaseUrl
    : '$configuredApiBaseUrl/';

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient() {
    _dio = Dio(
      BaseOptions(
        baseUrl: apiBaseUrl,
        connectTimeout: const Duration(seconds: 12),
        receiveTimeout: const Duration(seconds: 20),
        headers: const {'Accept': 'application/json'},
      ),
    );
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storage.read(key: _tokenKey);
          if (token != null) options.headers['Authorization'] = 'Bearer $token';
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401) {
            await _storage.delete(key: _tokenKey);
          }
          handler.next(error);
        },
      ),
    );
  }

  static const _tokenKey = 'jobkeep-mobile-token';
  static const _storage = FlutterSecureStorage();
  late final Dio _dio;

  Future<bool> hasToken() async =>
      (await _storage.read(key: _tokenKey)) != null;

  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  Future<void> _saveToken(JsonMap result) async {
    final token = stringValue(result['token']);
    if (token.isEmpty) throw const ApiException('A API não retornou a sessão.');
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<void> login(String email, String password) async {
    await _saveToken(
      await post('/auth/login', {'email': email.trim(), 'password': password}),
    );
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String role,
    String? companyName,
  }) async {
    await _saveToken(
      await post('/auth/register', {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'role': role,
        if (role == 'company')
          'companyName': companyName?.trim().isNotEmpty == true
              ? companyName!.trim()
              : name.trim(),
      }),
    );
  }

  String _path(String path) => path.startsWith('/') ? path.substring(1) : path;

  Future<JsonMap> get(String path) => _request(() => _dio.get(_path(path)));

  Future<JsonMap> post(String path, [JsonMap? body]) =>
      _request(() => _dio.post(_path(path), data: body));

  Future<JsonMap> put(String path, [JsonMap? body]) =>
      _request(() => _dio.put(_path(path), data: body));

  Future<JsonMap> patch(String path, [JsonMap? body]) =>
      _request(() => _dio.patch(_path(path), data: body));

  Future<JsonMap> delete(String path) =>
      _request(() => _dio.delete(_path(path)));

  Future<JsonMap> _request(Future<Response<dynamic>> Function() action) async {
    try {
      final response = await action();
      if (response.data is Map) {
        return Map<String, dynamic>.from(response.data as Map);
      }
      return <String, dynamic>{};
    } on DioException catch (error) {
      final body = error.response?.data;
      final message = body is Map && body['error'] != null
          ? body['error'].toString()
          : error.response == null
          ? 'Não foi possível conectar à API. Confira o endereço e se o servidor está ligado.'
          : 'Não foi possível concluir a operação.';
      throw ApiException(message);
    }
  }
}
