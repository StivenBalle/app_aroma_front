import 'package:flutter/foundation.dart';
import '../../data/repositories/auth_repository.dart';
import '../../domain/entities/user.dart';
import '../../domain/entities/address.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final AuthRepository _repository;

  AuthProvider(this._repository);

  AuthStatus _status = AuthStatus.unknown;
  User?     _user;
  bool      _loading = false;
  String?   _error;

  AuthStatus get status  => _status;
  User?      get user    => _user;
  bool       get loading => _loading;
  String?    get error   => _error;

  // ── Verificar sesión al arrancar la app ────────────────────────────────────
  Future<void> checkAuth() async {
    final loggedIn = await _repository.isLoggedIn();
    if (loggedIn) {
      _user = await _repository.getCurrentUser();
      _status = _user != null
          ? AuthStatus.authenticated
          : AuthStatus.unauthenticated;
    } else {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  // ── Login con email y contraseña ──────────────────────────────────────────
  Future<bool> login(String email, String password) async {
    _loading = true;
    _error   = null;
    notifyListeners();

    try {
      final body = await _repository.login(email, password);
      if (body == null) throw 'Respuesta inválida del servidor';

      _user    = AuthRepository.parseUser(body['user']);
      _status  = AuthStatus.authenticated;
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error   = e.toString();
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  // ── Registro ───────────────────────────────────────────────────────────────
  Future<bool> register(String name, String email, String password,
      {DateTime? dateOfBirth, String? referralCode}) async {
    _loading = true;
    _error   = null;
    notifyListeners();

    try {
      final body = await _repository.register(
        name, email, password,
        dateOfBirth: dateOfBirth,
        referralCode: referralCode,
      );
      if (body == null) throw 'Respuesta inválida del servidor';

      _user    = AuthRepository.parseUser(body['user']);
      _status  = AuthStatus.authenticated;
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error   = e.toString();
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  // ── Login con Google (el token ya fue guardado externamente) ──────────────
  Future<void> loginWithUser(User user) async {
    _user   = user;
    _status = AuthStatus.authenticated;
    notifyListeners();
  }

  /// Recarga el perfil desde el API y actualiza el usuario en memoria.
  Future<void> refreshUser() async {
    final updated = await _repository.getCurrentUser();
    if (updated != null) {
      _user = updated;
      notifyListeners();
    }
  }

  /// Actualiza el avatar del usuario en memoria tras subirlo.
  void updateAvatar(String avatarUrl) {
    if (_user != null) {
      _user = _user!.copyWith(avatarUrl: avatarUrl);
      notifyListeners();
    }
  }

  /// Sincroniza la lista de direcciones en el usuario en memoria.
  void updateAddresses(List<UserAddress> addresses) {
    if (_user != null) {
      _user = _user!.copyWith(addresses: addresses);
      notifyListeners();
    }
  }

  // ── Logout ─────────────────────────────────────────────────────────────────
  Future<void> logout() async {
    await _repository.logout();
    _user   = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }
}
