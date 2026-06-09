import 'package:flutter/foundation.dart';
import '../../core/network/api_client.dart';
import '../../domain/entities/address.dart';
import '../../domain/entities/user.dart';
import 'auth_provider.dart';

/// Gestiona las direcciones del usuario autenticado.
/// Las direcciones viven en users.addresses (columna JSONB) y se sincronizan
/// con AuthProvider para que User.addresses esté siempre actualizado.
class AddressProvider extends ChangeNotifier {
  final ApiClient _api;
  final AuthProvider _auth;

  AddressProvider(this._api, this._auth);

  bool _loading = false;
  String? _error;

  bool get loading => _loading;
  String? get error => _error;

  // Lee siempre desde el usuario autenticado (fuente de verdad)
  List<UserAddress> get addresses => _auth.user?.addresses ?? const [];

  UserAddress? get defaultAddress {
    if (addresses.isEmpty) return null;
    return addresses.firstWhere((a) => a.isDefault,
        orElse: () => addresses.first);
  }

  /// Recarga las direcciones del usuario desde la API y sincroniza con AuthProvider
  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final resp = await _api.get('/addresses');
      final raw = resp.data['data'];
      final list = (raw is List ? raw : [])
          .whereType<Map<String, dynamic>>()
          .map(UserAddress.fromJson)
          .toList();
      _syncToAuth(list);
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<UserAddress?> create({
    required String label,
    required String address,
    bool isDefault = false,
  }) async {
    try {
      final resp = await _api.post('/addresses', data: {
        'label': label,
        'address': address,
        'isDefault': isDefault,
      });
      final created =
          UserAddress.fromJson(resp.data['data'] as Map<String, dynamic>);
      // Recalcular default localmente
      var updated = List<UserAddress>.from(addresses);
      if (created.isDefault) {
        updated = updated.map((a) => a.copyWith(isDefault: false)).toList();
      }
      updated.add(created);
      _syncToAuth(updated);
      return created;
    } catch (_) {
      // Si falla la API, recarga desde servidor
      await load();
      return null;
    }
  }

  Future<bool> update(String id, {String? label, String? address}) async {
    try {
      final resp = await _api.patch('/addresses/$id', data: {
        if (label != null) 'label': label,
        if (address != null) 'address': address,
      });
      final updated =
          UserAddress.fromJson(resp.data['data'] as Map<String, dynamic>);
      final list = addresses.map((a) => a.id == id ? updated : a).toList();
      _syncToAuth(list);
      return true;
    } catch (_) {
      await load();
      return false;
    }
  }

  Future<bool> setDefault(String id) async {
    try {
      await _api.patch('/addresses/$id/default', data: {});
      final list =
          addresses.map((a) => a.copyWith(isDefault: a.id == id)).toList();
      _syncToAuth(list);
      return true;
    } catch (_) {
      await load();
      return false;
    }
  }

  Future<bool> delete(String id) async {
    try {
      await _api.delete('/addresses/$id');
      var list = addresses.where((a) => a.id != id).toList();
      // Si no queda ninguna default, asignar la primera
      if (list.isNotEmpty && !list.any((a) => a.isDefault)) {
        list[0] = list[0].copyWith(isDefault: true);
      }
      _syncToAuth(list);
      return true;
    } catch (_) {
      await load();
      return false;
    }
  }

  /// Actualiza User.addresses en AuthProvider (mantiene todo sincronizado)
  void _syncToAuth(List<UserAddress> list) {
    _auth.updateAddresses(list);
    notifyListeners();
  }

  void clear() {
    _syncToAuth([]);
  }
}
