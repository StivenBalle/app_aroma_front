class NutritionalInfo {
  final double? calories;
  final double? protein;
  final double? carbs;
  final double? fat;
  final double? fiber;
  final double? sugar;
  final List<String> allergens;

  const NutritionalInfo({
    this.calories,
    this.protein,
    this.carbs,
    this.fat,
    this.fiber,
    this.sugar,
    this.allergens = const [],
  });

  factory NutritionalInfo.fromJson(Map<String, dynamic> j) => NutritionalInfo(
        calories:  (j['calories'] as num?)?.toDouble(),
        protein:   (j['protein']  as num?)?.toDouble(),
        carbs:     (j['carbs']    as num?)?.toDouble(),
        fat:       (j['fat']      as num?)?.toDouble(),
        fiber:     (j['fiber']    as num?)?.toDouble(),
        sugar:     (j['sugar']    as num?)?.toDouble(),
        allergens: (j['allergens'] as List?)
                ?.map((a) => a.toString())
                .toList() ??
            [],
      );

  Map<String, dynamic> toJson() => {
        if (calories != null) 'calories': calories,
        if (protein  != null) 'protein':  protein,
        if (carbs    != null) 'carbs':    carbs,
        if (fat      != null) 'fat':      fat,
        if (fiber    != null) 'fiber':    fiber,
        if (sugar    != null) 'sugar':    sugar,
        if (allergens.isNotEmpty) 'allergens': allergens,
      };

  bool get isEmpty =>
      calories == null && protein == null && carbs == null &&
      fat == null && fiber == null && sugar == null && allergens.isEmpty;
}
