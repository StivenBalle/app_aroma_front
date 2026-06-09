import 'package:equatable/equatable.dart';
import 'address.dart';

export 'address.dart'; // re-exportar para acceso fácil

enum UserRole { user, admin }

enum UserStatus { active, blocked }

class User extends Equatable {
  final String id;
  final String name;
  final String email;
  final String? phone;
  final String? avatarUrl;
  final UserRole role;
  final UserStatus status;
  final int loyaltyPoints;
  final DateTime? dateOfBirth;
  final String? referralCode;
  // Direcciones del usuario — viven en la columna users.addresses (JSONB)
  final List<UserAddress> addresses;

  const User({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.avatarUrl,
    this.role = UserRole.user,
    this.status = UserStatus.active,
    this.loyaltyPoints = 0,
    this.dateOfBirth,
    this.referralCode,
    this.addresses = const [],
  });

  bool get isAdmin => role == UserRole.admin;
  bool get isBlocked => status == UserStatus.blocked;

  /// Dirección principal del usuario (isDefault=true o primera disponible)
  UserAddress? get defaultAddress {
    if (addresses.isEmpty) return null;
    return addresses.firstWhere(
      (a) => a.isDefault,
      orElse: () => addresses.first,
    );
  }

  User copyWith({
    UserStatus? status,
    int? loyaltyPoints,
    String? avatarUrl,
    List<UserAddress>? addresses,
    DateTime? dateOfBirth,
    String? referralCode,
  }) =>
      User(
        id: id,
        name: name,
        email: email,
        phone: phone,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        role: role,
        status: status ?? this.status,
        loyaltyPoints: loyaltyPoints ?? this.loyaltyPoints,
        dateOfBirth: dateOfBirth ?? this.dateOfBirth,
        referralCode: referralCode ?? this.referralCode,
        addresses: addresses ?? this.addresses,
      );

  @override
  List<Object?> get props => [id, email];
}
