import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../domain/entities/user.dart';
import '../../domain/entities/address.dart';

class AuthRepository {
  final ApiClient _api;

  AuthRepository(this._api);

  // ── Login ──────────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>?> loginUser(String email, String password) => login(email, password);

  Future<Map<String, dynamic>?> login(String email, String password) async {
    try {
      final res = await _api.post(ApiEndpoints.login, data: {
        'email': email.trim(),
        'password': password,
      });
      final body = res.data['data'];
      await _api.saveToken(body['token']);
      return body;
    } on DioException catch (e) {
      throw e.message ?? 'Error al iniciar sesión';
    }
  }

  // ── Registro ───────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>?> register(
      String name, String email, String password,
      {DateTime? dateOfBirth, String? referralCode}) async {
    try {
      final data = <String, dynamic>{
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        if (dateOfBirth != null)
          'dateOfBirth': dateOfBirth.toIso8601String().substring(0, 10),
        if (referralCode != null && referralCode.trim().isNotEmpty)
          'referralCode': referralCode.trim().toUpperCase(),
      };
      final res = await _api.post(ApiEndpoints.register, data: data);
      final body = res.data['data'];
      await _api.saveToken(body['token']);
      return body;
    } on DioException catch (e) {
      throw e.message ?? 'Error al registrarse';
    }
  }

  // ── Obtener usuario actual desde el API ────────────────────────────────────
  Future<User?> getCurrentUser() async {
    try {
      final res = await _api.get(ApiEndpoints.me);
      return _mapUser(res.data['data']);
    } on DioException {
      return null;
    }
  }

  // ── Verificar si hay sesión activa ─────────────────────────────────────────
  Future<bool> isLoggedIn() => _api.hasToken();

  // ── Cerrar sesión ──────────────────────────────────────────────────────────
  Future<void> logout() => _api.clearToken();

  // ── Mapear respuesta del API → entidad User de Flutter ────────────────────
  static User parseUser(Map<String, dynamic> json) => _mapUser(json);

  static User _mapUser(Map<String, dynamic> json) {
    // Mapear direcciones desde el JSON (columna addresses en users)
    final rawAddresses = json['addresses'];
    List<UserAddress> addresses = const [];
    if (rawAddresses is List) {
      addresses = rawAddresses
          .whereType<Map<String, dynamic>>()
          .map(UserAddress.fromJson)
          .toList();
    }
    DateTime? dateOfBirth;
    if (json['dateOfBirth'] != null) {
      try { dateOfBirth = DateTime.parse(json['dateOfBirth'] as String); } catch (_) {}
    }

    return User(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      role: (json['role'] as String?) == 'ADMIN'
          ? UserRole.admin
          : UserRole.user,
      loyaltyPoints: (json['loyaltyPoints'] as num?)?.toInt() ?? 0,
      dateOfBirth: dateOfBirth,
      referralCode: json['referralCode'] as String?,
      addresses: addresses,
    );
  }
}
