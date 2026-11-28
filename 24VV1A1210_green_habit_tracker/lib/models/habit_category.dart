import 'package:flutter/material.dart';

/// Category metadata definition
class HabitCategory {
  final String id;
  final String name;
  final String emoji;
  final String icon;
  final Color color;
  final double defaultCO2;

  const HabitCategory({
    required this.id,
    required this.name,
    required this.emoji,
    required this.icon,
    required this.color,
    this.defaultCO2 = 1.0,
  });
}

class HabitCategories {
  static const List<HabitCategory> all = [
    HabitCategory(
      id: 'nature',
      name: 'Nature & Plants',
      emoji: '🌱',
      icon: 'eco_outlined',
      color: Color(0xFF2D6A4F),
      defaultCO2: 0.5,
    ),
    HabitCategory(
      id: 'recycling',
      name: 'Waste & Recycling',
      emoji: '♻️',
      icon: 'recycling_outlined',
      color: Color(0xFF40916C),
      defaultCO2: 0.4,
    ),
    HabitCategory(
      id: 'water',
      name: 'Water Conservation',
      emoji: '💧',
      icon: 'water_drop_outlined',
      color: Color(0xFF0077B6),
      defaultCO2: 0.8,
    ),
    HabitCategory(
      id: 'energy',
      name: 'Clean Energy',
      emoji: '⚡',
      icon: 'lightbulb_outline',
      color: Color(0xFFF4A261),
      defaultCO2: 1.2,
    ),
    HabitCategory(
      id: 'transport',
      name: 'Eco Transport',
      emoji: '🚲',
      icon: 'directions_bike_outlined',
      color: Color(0xFF2A9D8F),
      defaultCO2: 2.0,
    ),
    HabitCategory(
      id: 'shopping',
      name: 'Conscious Shopping',
      emoji: '🛍️',
      icon: 'shopping_bag_outlined',
      color: Color(0xFFE76F51),
      defaultCO2: 0.5,
    ),
    HabitCategory(
      id: 'lifestyle',
      name: 'Green Living',
      emoji: '🍃',
      icon: 'favorite_outlined',
      color: Color(0xFF52B788),
      defaultCO2: 0.6,
    ),
  ];

  static HabitCategory byId(String id) {
    return all.firstWhere(
      (c) => c.id.toLowerCase() == id.toLowerCase(),
      orElse: () => all.last, // default to lifestyle
    );
  }

  static IconData getIconData(String iconName) {
    switch (iconName) {
      case 'eco_outlined':
      case 'eco':
        return Icons.eco_outlined;
      case 'recycling_outlined':
      case 'recycling':
        return Icons.recycling_outlined;
      case 'water_drop_outlined':
      case 'water_drop':
        return Icons.water_drop_outlined;
      case 'lightbulb_outline':
      case 'lightbulb':
        return Icons.lightbulb_outline;
      case 'directions_bike_outlined':
      case 'directions_bike':
        return Icons.directions_bike_outlined;
      case 'shopping_bag_outlined':
      case 'shopping_bag':
        return Icons.shopping_bag_outlined;
      case 'shower':
        return Icons.shower;
      case 'power_off':
        return Icons.power_off;
      case 'park':
        return Icons.park_outlined;
      default:
        return Icons.favorite_outlined;
    }
  }
}

class EnvironmentalImpactConfig {
  static double getCO2Value(String category) {
    return HabitCategories.byId(category).defaultCO2;
  }
}
