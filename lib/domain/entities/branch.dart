import 'package:equatable/equatable.dart';

class Branch extends Equatable {
  final String id;
  final String name;
  final String address;
  final String city;
  final String phone;
  final String hours;
  final double latitude;
  final double longitude;
  final String? imageUrl;

  const Branch({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    required this.phone,
    required this.hours,
    required this.latitude,
    required this.longitude,
    this.imageUrl,
  });

  @override
  List<Object?> get props => [id];
}
