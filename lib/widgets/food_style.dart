import 'package:flutter/material.dart';
import '../models/location_model.dart';

/// Ikon dan warna marker berdasarkan jenis makanan (ditebak dari nama
/// dan deskripsi). Jika tidak cocok, dipakai ikon restoran standar.
class FoodStyle {
  final IconData icon;
  final Color color;
  final String label;

  const FoodStyle(this.icon, this.color, this.label);

  static const FoodStyle _default =
      FoodStyle(Icons.restaurant, Colors.orange, 'Tempat makan');

  static const List<(List<String>, FoodStyle)> _rules = [
    (
      ['kopi', 'coffee', 'kafe', 'cafe', 'teh', 'boba', 'jus'],
      FoodStyle(Icons.local_cafe, Colors.brown, 'Minuman / kafe'),
    ),
    (
      ['bakso', 'soto', 'mie', 'mi ', 'ramen', 'sop'],
      FoodStyle(Icons.ramen_dining, Colors.deepOrange, 'Mie / kuah'),
    ),
    (
      ['ayam', 'bebek', 'sate', 'geprek', 'lele'],
      FoodStyle(Icons.kebab_dining, Colors.red, 'Lauk / bakaran'),
    ),
    (
      ['nasi'],
      FoodStyle(Icons.rice_bowl, Colors.amber, 'Nasi'),
    ),
    (
      ['roti', 'kue', 'donat', 'martabak', 'es krim', 'dessert'],
      FoodStyle(Icons.bakery_dining, Colors.pink, 'Roti / kue'),
    ),
  ];

  static FoodStyle of(LocationModel loc) {
    final text = '${loc.name} ${loc.description}'.toLowerCase();
    for (final (keywords, style) in _rules) {
      if (keywords.any(text.contains)) return style;
    }
    return _default;
  }
}
