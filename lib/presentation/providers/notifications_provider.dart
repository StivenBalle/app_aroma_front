import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppNotification {
  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool read;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.read = false,
  });

  AppNotification copyWith({bool? read}) => AppNotification(
        id: id,
        title: title,
        body: body,
        createdAt: createdAt,
        read: read ?? this.read,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'createdAt': createdAt.toIso8601String(),
        'read': read,
      };

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'] as String,
        title: j['title'] as String,
        body: j['body'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
        read: (j['read'] as bool?) ?? false,
      );
}

class NotificationsProvider extends ChangeNotifier {
  String? _userId;

  // Clave con prefijo de usuario para que cada cuenta tenga sus propias notificaciones
  String get _prefsKey => _userId != null ? 'notifs_$_userId' : 'notifs_guest';

  final List<AppNotification> _notifications = [];
  bool _loaded = false;

  NotificationsProvider();   // No carga nada hasta que se llame init()

  List<AppNotification> get all => List.unmodifiable(_notifications);
  int get unreadCount => _notifications.where((n) => !n.read).length;

  /// Inicializa el provider para un usuario concreto.
  /// Limpia datos anteriores y carga los del nuevo usuario.
  Future<void> init(String userId) async {
    if (_userId == userId) return;   // ya estamos con este usuario
    _userId = userId;
    _notifications.clear();
    _loaded = false;
    await _loadFromPrefs();
  }

  // ── Persistencia ─────────────────────────────────────────────────────────
  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw   = prefs.getString(_prefsKey);
      if (raw != null) {
        final list = (jsonDecode(raw) as List)
            .map((j) => AppNotification.fromJson(j as Map<String, dynamic>))
            .toList();
        _notifications.clear();
        _notifications.addAll(list);
      }
    } catch (_) {}
    _loaded = true;
    notifyListeners();
  }

  Future<void> _saveToPrefs() async {
    if (_userId == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      // Guardar solo las últimas 50 notificaciones
      final toSave = _notifications.take(50).map((n) => n.toJson()).toList();
      await prefs.setString(_prefsKey, jsonEncode(toSave));
    } catch (_) {}
  }

  /// Limpia notificaciones y resetea el usuario al cerrar sesión.
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    if (_userId != null) await prefs.remove(_prefsKey);
    _notifications.clear();
    _userId = null;
    _loaded = false;
    notifyListeners();
  }

  // ── Acciones ─────────────────────────────────────────────────────────────
  void markAsRead(String id) {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx != -1) {
      _notifications[idx] = _notifications[idx].copyWith(read: true);
      notifyListeners();
      _saveToPrefs();
    }
  }

  void markAllAsRead() {
    for (var i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(read: true);
    }
    notifyListeners();
    _saveToPrefs();
  }

  void addOrderNotification(String orderId, String status) {
    _add(AppNotification(
      id: '${DateTime.now().millisecondsSinceEpoch}_order',
      title: 'Pedido recibido',
      body:
          'Tu pedido #${orderId.length >= 8 ? orderId.substring(0, 8).toUpperCase() : orderId.toUpperCase()} ha sido confirmado.',
      createdAt: DateTime.now(),
    ));
  }

  void addStatusChangeNotification(String orderId, dynamic status) {
    final shortId = orderId.length >= 8
        ? orderId.substring(0, 8).toUpperCase()
        : orderId.toUpperCase();

    String title;
    String body;

    final statusStr = status.toString().split('.').last;
    switch (statusStr) {
      case 'processing':
        title = 'Pedido en preparación';
        body  = 'Tu pedido #$shortId ya está siendo preparado.';
        break;
      case 'ready':
        title = 'Pedido listo';
        body  = 'Tu pedido #$shortId está listo para ser retirado / enviado.';
        break;
      case 'delivered':
        title = 'Pedido entregado';
        body  = 'Tu pedido #$shortId fue entregado. ¡Disfruta tu café!';
        break;
      case 'cancelled':
        title = 'Pedido cancelado';
        body  = 'Tu pedido #$shortId ha sido cancelado. Contacta al local si tienes dudas.';
        break;
      default:
        title = 'Actualización de pedido';
        body  = 'El estado de tu pedido #$shortId fue actualizado.';
    }

    _add(AppNotification(
      id: '${DateTime.now().millisecondsSinceEpoch}_$shortId',
      title: title,
      body: body,
      createdAt: DateTime.now(),
    ));
  }

  void addNotification(String title, String body) {
    _add(AppNotification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      body: body,
      createdAt: DateTime.now(),
    ));
  }

  void _add(AppNotification n) {
    _notifications.insert(0, n);
    notifyListeners();
    _saveToPrefs();
  }
}
