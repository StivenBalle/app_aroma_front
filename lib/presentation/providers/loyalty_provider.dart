import 'package:flutter/foundation.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';

/// Resultado de un canje exitoso.
class RedemptionResult {
  final String   code;
  final DateTime expiresAt;
  const RedemptionResult({required this.code, required this.expiresAt});
}

class PointsTransaction {
  final String description;
  final int points;
  final DateTime date;
  final bool isEarned;

  const PointsTransaction({
    required this.description,
    required this.points,
    required this.date,
    required this.isEarned,
  });
}

class LoyaltyReward {
  final String id;
  final String name;
  final String description;
  final int pointsCost;
  final String icon;

  const LoyaltyReward({
    required this.id,
    required this.name,
    required this.description,
    required this.pointsCost,
    required this.icon,
  });
}

class LoyaltyProvider extends ChangeNotifier {
  int _points = 0;
  String? _redeemedCoupon;
  final List<PointsTransaction> _history = [];

  static const List<LoyaltyReward> rewards = [
    LoyaltyReward(
      id: 'r1',
      name: 'Café gratis',
      description: 'Una bebida de cualquier tamaño',
      pointsCost: 200,
      icon: '☕',
    ),
    LoyaltyReward(
      id: 'r2',
      name: '10% de descuento',
      description: 'En tu próximo pedido',
      pointsCost: 100,
      icon: '🏷️',
    ),
    LoyaltyReward(
      id: 'r3',
      name: 'Shot extra gratis',
      description: 'Agrega un shot a cualquier bebida',
      pointsCost: 50,
      icon: '⚡',
    ),
    LoyaltyReward(
      id: 'r4',
      name: 'Postre del día',
      description: 'Un postre a tu elección',
      pointsCost: 300,
      icon: '🍰',
    ),
  ];

  int get points => _points;

  /// Sincroniza los puntos desde el perfil del usuario (API).
  void setPoints(int value) {
    if (_points != value) {
      _points = value;
      notifyListeners();
    }
  }
  List<PointsTransaction> get history => List.unmodifiable(_history);
  String? get redeemedCoupon => _redeemedCoupon;

  String get tier {
    if (_points >= 500) return 'Gold';
    if (_points >= 200) return 'Silver';
    return 'Bronze';
  }

  int get nextTierPoints {
    if (_points >= 500) return 0;
    if (_points >= 200) return 500 - _points;
    return 200 - _points;
  }

  bool _historyLoaded = false;
  bool get historyLoaded => _historyLoaded;

  /// Carga puntos + historial real desde el API.
  Future<void> loadFromApi(ApiClient api) async {
    try {
      final resp = await api.get(ApiEndpoints.myPoints);
      final data = resp.data['data'] as Map<String, dynamic>;
      final pts  = (data['points'] as num).toInt();
      final rawHistory = data['history'] as List? ?? [];

      _points = pts;
      _history.clear();
      for (final h in rawHistory) {
        _history.add(PointsTransaction(
          description: h['description'] as String? ?? '',
          points:      (h['points'] as num).toInt(),
          date:        DateTime.parse(h['createdAt'] as String),
          isEarned:    (h['isEarned'] as bool?) ?? true,
        ));
      }
      _historyLoaded = true;
      notifyListeners();
    } catch (_) {}
  }

  void earnPoints(int amount, String description) {
    _points += amount;
    _history.insert(
      0,
      PointsTransaction(
        description: description,
        points: amount,
        date: DateTime.now(),
        isEarned: true,
      ),
    );
    notifyListeners();
  }

  /// Canjea una recompensa llamando al API.
  /// Retorna el código generado por el servidor si fue exitoso,
  /// o lanza una excepción con el mensaje de error.
  Future<RedemptionResult> redeemRewardApi(ApiClient api, LoyaltyReward reward) async {
    if (_points < reward.pointsCost) {
      throw Exception('Puntos insuficientes');
    }
    final resp = await api.post(ApiEndpoints.redeem, data: {'rewardId': reward.id});
    final data = resp.data['data'] as Map<String, dynamic>;
    final redemption = data['redemption'] as Map<String, dynamic>;

    // Actualizar estado local
    _points -= reward.pointsCost;
    _history.insert(
      0,
      PointsTransaction(
        description: 'Canje: ${reward.name}',
        points: reward.pointsCost,
        date: DateTime.now(),
        isEarned: false,
      ),
    );
    notifyListeners();

    return RedemptionResult(
      code:      redemption['code'] as String,
      expiresAt: DateTime.parse(redemption['expiresAt'] as String),
    );
  }


  /// Mantener compatibilidad local (no llama al API).
  bool redeemReward(LoyaltyReward reward) {
    if (_points < reward.pointsCost) return false;
    _points -= reward.pointsCost;
    _history.insert(
      0,
      PointsTransaction(
        description: 'Canje: ${reward.name}',
        points: reward.pointsCost,
        date: DateTime.now(),
        isEarned: false,
      ),
    );
    notifyListeners();
    return true;
  }

  double _couponDiscountDecimal = 0.0;

  /// Aplica un cupón ya validado por el API.
  /// [discountPercent] viene del servidor (ej: 20 → 20%).
  void applyValidatedCoupon(String code, double discountPercent) {
    _redeemedCoupon          = code.toUpperCase();
    _couponDiscountDecimal   = discountPercent / 100.0;
    notifyListeners();
  }

  /// Fracción de descuento (0.0 – 1.0) para calcular el total.
  double get couponDiscount => _couponDiscountDecimal;

  void clearCoupon() {
    _redeemedCoupon        = null;
    _couponDiscountDecimal = 0.0;
    notifyListeners();
  }
}
