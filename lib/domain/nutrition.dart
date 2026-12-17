/// Değişmez besin toplamı (kcal + makrolar). Birimler: kcal, gram.
class Nutrition {
  const Nutrition({
    this.kcal = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
  });

  static const zero = Nutrition();

  final double kcal;
  final double protein;
  final double carbs;
  final double fat;

  Nutrition operator +(Nutrition o) => Nutrition(
        kcal: kcal + o.kcal,
        protein: protein + o.protein,
        carbs: carbs + o.carbs,
        fat: fat + o.fat,
      );

  Nutrition scaled(double factor) => Nutrition(
        kcal: kcal * factor,
        protein: protein * factor,
        carbs: carbs * factor,
        fat: fat * factor,
      );

  @override
  bool operator ==(Object other) =>
      other is Nutrition &&
      other.kcal == kcal &&
      other.protein == protein &&
      other.carbs == carbs &&
      other.fat == fat;

  @override
  int get hashCode => Object.hash(kcal, protein, carbs, fat);

  @override
  String toString() =>
      'Nutrition(kcal: $kcal, protein: $protein, carbs: $carbs, fat: $fat)';
}
