class RecipeMaterial {
  final String materialName;
  final double ratio; // Kg of material per 1 Kg of product

  RecipeMaterial(this.materialName, this.ratio);
}

class ProductRecipe {
  final String productName;
  final List<RecipeMaterial> ingredients;
  final double yieldFactor; // 1kg Input -> Xkg Output

  ProductRecipe({
    required this.productName,
    required this.ingredients,
    this.yieldFactor = 0.9,
  });
}

final List<ProductRecipe> appRecipes = [
  ProductRecipe(
    productName: "Candy",
    ingredients: [
      RecipeMaterial("Sugar", 0.5),
      RecipeMaterial("Glucose", 0.4),
      RecipeMaterial("Flavor", 0.01),
    ],
  ),
  ProductRecipe(
    productName: "Jelly",
    ingredients: [
      RecipeMaterial("Pectin", 0.2),
      RecipeMaterial("Sugar", 0.6),
      RecipeMaterial("Fruit Pulp", 0.2),
    ],
  ),
];
