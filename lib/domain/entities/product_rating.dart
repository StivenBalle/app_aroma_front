import 'package:equatable/equatable.dart';

class ProductRating extends Equatable {
  final String id;
  final String productId;
  final String productName;
  final String productImageUrl;
  final String userId;
  final String userName;
  final int stars;
  final String? comment;
  final DateTime ratedAt;

  const ProductRating({
    required this.id,
    required this.productId,
    required this.productName,
    required this.productImageUrl,
    required this.userId,
    required this.userName,
    required this.stars,
    this.comment,
    required this.ratedAt,
  });

  @override
  List<Object?> get props => [id];
}
