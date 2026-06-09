import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'api_endpoints.dart';

class ApiClient {
  static const _tokenKey = 'jwt_token';

  final Dio _dio;
  final FlutterSecureStorage _storage;

  /// Callback que se dispara cuando la cuenta está bloqueada (401 + "suspendida").
  /// Usado para cerrar sesión automáticamente.
  void Function(String message)? onAccountBlocked;

  ApiClient()
      : _dio = Dio(BaseOptions(
          baseUrl: ApiEndpoints.baseUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 20),
          headers: {'Content-Type': 'application/json'},
        )),
        _storage = const FlutterSecureStorage() {
    _dio.interceptors.add(_AuthInterceptor(_storage));
    _dio.interceptors.add(_RetryInterceptor());
    _dio.interceptors.add(_BlockedAccountInterceptor(this));
    _dio.interceptors.add(_ErrorInterceptor());
  }

  // ── Métodos HTTP ──────────────────────────────────────────────────────────
  Future<Response> get(String path, {Map<String, dynamic>? params}) =>
      _dio.get(path, queryParameters: params);

  Future<Response> post(String path, {dynamic data}) =>
      _dio.post(path, data: data);

  Future<Response> patch(String path, {dynamic data}) =>
      _dio.patch(path, data: data);

  Future<Response> delete(String path) => _dio.delete(path);

  // ── Token ─────────────────────────────────────────────────────────────────
  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  Future<String?> getToken() => _storage.read(key: _tokenKey);

  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  Future<bool> hasToken() async {
    final t = await _storage.read(key: _tokenKey);
    return t != null && t.isNotEmpty;
  }
}

// ── Inyecta el JWT en cada request ────────────────────────────────────────────
class _AuthInterceptor extends Interceptor {
  final FlutterSecureStorage _storage;
  static const _tokenKey = 'jwt_token';

  _AuthInterceptor(this._storage);

  @override
  void onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await _storage.read(key: _tokenKey);
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }
}

// ── Reintento automático (1 vez) en errores de conexión ──────────────────────
class _RetryInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final isConnError = err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.connectionError ||
        err.type == DioExceptionType.receiveTimeout;

    if (isConnError) {
      try {
        await Future.delayed(const Duration(seconds: 2));
        final opts = err.requestOptions;
        final dio = Dio(BaseOptions(
          baseUrl: opts.baseUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 20),
          headers: opts.headers,
        ));
        final response = await dio.fetch(opts);
        return handler.resolve(response);
      } catch (_) {
        // Si el reintento también falla, pasa al siguiente interceptor
      }
    }
    handler.next(err);
  }
}

// ── Detecta cuenta bloqueada y dispara callback de logout ────────────────────
class _BlockedAccountInterceptor extends Interceptor {
  final ApiClient _client;
  _BlockedAccountInterceptor(this._client);

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == 401) {
      final data = err.response?.data;
      final msg = data is Map ? data['message']?.toString() ?? '' : '';
      if (msg.toLowerCase().contains('suspendida') ||
          msg.toLowerCase().contains('bloqueada')) {
        // Disparar logout automático en el siguiente frame
        _client.onAccountBlocked?.call(
          'Tu cuenta ha sido suspendida. Contacta al administrador.');
      }
    }
    handler.next(err);
  }
}

// ── Maneja errores globales ───────────────────────────────────────────────────
class _ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final msg = _extractMessage(err);
    handler.next(DioException(
      requestOptions: err.requestOptions,
      response: err.response,
      type: err.type,
      error: msg,
      message: msg,
    ));
  }

  String _extractMessage(DioException err) {
    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout) {
      return 'Sin conexión al servidor. Verifica tu red.';
    }
    if (err.type == DioExceptionType.connectionError) {
      return 'No se pudo conectar al servidor.';
    }
    final data = err.response?.data;
    if (data is Map && data['message'] != null) {
      final m = data['message'];
      return m is List ? m.first.toString() : m.toString();
    }
    switch (err.response?.statusCode) {
      case 401: return 'Sesión expirada. Inicia sesión de nuevo.';
      case 403: return 'No tienes permisos para realizar esta acción.';
      case 404: return 'Recurso no encontrado.';
      case 429: return 'Demasiadas solicitudes. Espera un momento.';
      case 500: return 'Error interno del servidor.';
    }
    return 'Ocurrió un error inesperado.';
  }
}
