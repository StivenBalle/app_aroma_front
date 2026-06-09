import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../domain/entities/user.dart';

/// Provider para el flujo de autenticación con Google.
///
/// CONFIGURACIÓN REQUERIDA:
/// ─────────────────────────────────────────────────────────
/// Android → android/app/google-services.json  (de Firebase Console)
/// iOS     → ios/Runner/GoogleService-Info.plist
/// Web     → clientId en GoogleSignIn(clientId: '...')
///
/// Mientras no configures Firebase, el botón simula el flujo
/// con un usuario de prueba (mock) para desarrollo local.
/// ─────────────────────────────────────────────────────────
class GoogleAuthProvider extends ChangeNotifier {
  static const bool _useMock = true; // ← Cambia a false cuando configures Firebase

  final _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);

  bool _loading = false;
  String? _error;

  bool get loading => _loading;
  String? get error => _error;

  Future<User?> signIn() async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      if (_useMock) {
        // ── MODO DESARROLLO ──────────────────────────────────────
        await Future.delayed(const Duration(milliseconds: 1200));
        _loading = false;
        notifyListeners();
        return const User(
          id: 'google-mock-001',
          name: 'Usuario Google',
          email: 'usuario@gmail.com',
          role: UserRole.user,
        );
      }

      // ── MODO PRODUCCIÓN (requiere google-services.json) ──────
      final account = await _googleSignIn.signIn();
      if (account == null) {
        _loading = false;
        notifyListeners();
        return null; // usuario canceló
      }

      _loading = false;
      notifyListeners();
      return User(
        id: account.id,
        name: account.displayName ?? 'Usuario',
        email: account.email,
        avatarUrl: account.photoUrl,
        role: UserRole.user,
      );
    } catch (e) {
      _error = 'No se pudo iniciar sesión con Google.';
      _loading = false;
      notifyListeners();
      return null;
    }
  }

  Future<void> signOut() async {
    if (!_useMock) await _googleSignIn.signOut();
  }
}
