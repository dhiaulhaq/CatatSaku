import 'package:material_ui/material_ui.dart';

class CategoryIcons {
  static const Map<String, IconData> map = {
    'restaurant': Icons.restaurant_rounded,
    'shopping_cart': Icons.shopping_cart_rounded,
    'directions_car': Icons.directions_car_rounded,
    'receipt_long': Icons.receipt_long_rounded,
    'local_cafe': Icons.local_cafe_rounded,
    'medical_services': Icons.medical_services_rounded,
    'movie': Icons.movie_rounded,
    'school': Icons.school_rounded,
    'home': Icons.home_rounded,
    'phone_android': Icons.phone_android_rounded,
    'flight': Icons.flight_rounded,
    'pets': Icons.pets_rounded,
    'fitness_center': Icons.fitness_center_rounded,
    'card_giftcard': Icons.card_giftcard_rounded,
    'payments': Icons.payments_rounded,
    'work': Icons.work_rounded,
    'trending_up': Icons.trending_up_rounded,
    'storefront': Icons.storefront_rounded,
    'savings': Icons.savings_rounded,
    'category': Icons.category_rounded,
  };

  static const List<int> palette = [
    0xFFE53935, // Red
    0xFFFB8C00, // Orange
    0xFFFDD835, // Amber
    0xFF43A047, // Green
    0xFF00897B, // Teal
    0xFF039BE5, // Light Blue
    0xFF1E88E5, // Blue
    0xFF3949AB, // Indigo
    0xFF8E24AA, // Purple
    0xFFD81B60, // Pink
    0xFF6D4C41, // Brown
    0xFF546E7A, // Blue Grey
  ];

  static IconData fromKey(String key) {
    return map[key] ?? Icons.category_rounded;
  }
}
