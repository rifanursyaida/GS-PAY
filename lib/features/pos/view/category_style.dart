import 'package:flutter/material.dart';

/// Accent color per product category (used for icon tiles).
Color categoryColor(String category) {
  switch (category) {
    case 'Coffee':
      return const Color(0xFF6D4C41);
    case 'Non-Coffee':
      return const Color(0xFF2E7D32);
    case 'Pastry':
      return const Color(0xFFEF6C00);
    case 'Snacks':
      return const Color(0xFF6A1B9A);
    default:
      return const Color(0xFF6D4C41);
  }
}
