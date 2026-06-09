/// Dirección de entrega del usuario.
/// Se almacena como JSON array en la columna users.addresses (sin userId redundante).
class UserAddress {
  final String id;
  final String label;
  final String address;
  final bool isDefault;

  const UserAddress({
    required this.id,
    required this.label,
    required this.address,
    this.isDefault = false,
  });

  UserAddress copyWith({String? label, String? address, bool? isDefault}) =>
      UserAddress(
        id: id,
        label: label ?? this.label,
        address: address ?? this.address,
        isDefault: isDefault ?? this.isDefault,
      );

  static UserAddress fromJson(Map<String, dynamic> j) => UserAddress(
        id: (j['id'] as String?) ?? '',
        label: (j['label'] as String?) ?? '',
        address: (j['address'] as String?) ?? '',
        isDefault: (j['isDefault'] as bool?) ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'address': address,
        'isDefault': isDefault,
      };
}
