import 'package:flutter/material.dart';

abstract final class CategoryIcons {
  static IconData of(String? key) {
    switch (key) {
      case 'back':
        return Icons.accessibility_new;
      case 'shoulders':
        return Icons.sports_gymnastics;
      case 'legs':
        return Icons.directions_walk;
      case 'abs':
        return Icons.self_improvement;
      case 'cardio':
        return Icons.directions_run;
      default:
        return Icons.fitness_center;
    }
  }
}
