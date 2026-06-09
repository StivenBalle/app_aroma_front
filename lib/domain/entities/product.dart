import 'package:equatable/equatable.dart';
import 'nutritional_info.dart';

export 'nutritional_info.dart';

enum ProductCategory { hotCoffee, coldCoffee, other }

class Product extends Equatable {
  final String id;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final ProductCategory category;
  final double rating;
  final int reviewCount;
  final List<String> sizes;
  final bool isPopular;
  final int stock;
  final bool isActive;
  final NutritionalInfo? nutritionalInfo;

  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
    required this.rating,
    required this.reviewCount,
    required this.sizes,
    this.isPopular = false,
    this.stock = 10,
    this.isActive = true,
    this.nutritionalInfo,
  });

  Product copyWith({
    String? name,
    String? description,
    double? price,
    String? imageUrl,
    ProductCategory? category,
    double? rating,
    int? reviewCount,
    List<String>? sizes,
    bool? isPopular,
    int? stock,
    bool? isActive,
    NutritionalInfo? nutritionalInfo,
    bool clearNutritionalInfo = false,
  }) {
    return Product(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      category: category ?? this.category,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      sizes: sizes ?? this.sizes,
      isPopular: isPopular ?? this.isPopular,
      stock: stock ?? this.stock,
      isActive: isActive ?? this.isActive,
      nutritionalInfo: clearNutritionalInfo
          ? null
          : (nutritionalInfo ?? this.nutritionalInfo),
    );
  }

  @override
  List<Object?> get props => [id];
}
