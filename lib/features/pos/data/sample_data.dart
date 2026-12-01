import 'package:flutter/material.dart';

import '../models/pos_models.dart';

/// Dummy catalog for the frontend phase.
/// Replace with a ProductRepository once the backend is ready.
class SampleData {
  SampleData._();

  static const List<Product> products = [
    Product(id: 1, name: 'Espresso', category: 'Coffee', price: 18000, icon: Icons.coffee_rounded),
    Product(id: 2, name: 'Americano', category: 'Coffee', price: 22000, icon: Icons.coffee_rounded),
    Product(id: 3, name: 'Cafe Latte', category: 'Coffee', price: 28000, icon: Icons.local_cafe_rounded),
    Product(id: 4, name: 'Cappuccino', category: 'Coffee', price: 28000, icon: Icons.local_cafe_rounded),
    Product(id: 5, name: 'Caramel Macchiato', category: 'Coffee', price: 34000, icon: Icons.local_cafe_rounded),
    Product(id: 6, name: 'Es Kopi Susu', category: 'Coffee', price: 24000, icon: Icons.local_drink_rounded),
    Product(id: 7, name: 'V60 Pour Over', category: 'Coffee', price: 32000, icon: Icons.coffee_maker_rounded),
    Product(id: 8, name: 'Matcha Latte', category: 'Non-Coffee', price: 30000, icon: Icons.emoji_food_beverage_rounded),
    Product(id: 9, name: 'Chocolate', category: 'Non-Coffee', price: 27000, icon: Icons.local_cafe_rounded),
    Product(id: 10, name: 'Lemon Tea', category: 'Non-Coffee', price: 20000, icon: Icons.local_drink_rounded),
    Product(id: 11, name: 'Croissant', category: 'Pastry', price: 25000, icon: Icons.bakery_dining_rounded),
    Product(id: 12, name: 'Cheesecake', category: 'Pastry', price: 35000, icon: Icons.cake_rounded),
    Product(id: 13, name: 'Butter Cookies', category: 'Snacks', price: 15000, icon: Icons.cookie_rounded),
    Product(id: 14, name: 'Chicken Sandwich', category: 'Snacks', price: 38000, icon: Icons.lunch_dining_rounded),
    Product(id: 15, name: 'Mineral Water', category: 'Snacks', price: 8000, icon: Icons.water_drop_rounded),
  ];
}
