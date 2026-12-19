import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/meal_summary.dart';

/// Keeps the user's favorite recipes and saves them on the device.
///
/// Listeners are notified on every change, so the UI (hearts, the favorites
/// screen, the counter badge) updates immediately.
class FavoritesService extends ChangeNotifier {
  static const String storageKey = 'favorite_meals';

  final SharedPreferences _prefs;
  final List<MealSummary> _favorites;

  FavoritesService._(this._prefs, this._favorites);

  /// Reads the saved favorites. A corrupt entry is ignored instead of crashing.
  factory FavoritesService(SharedPreferences prefs) {
    final saved = <MealSummary>[];
    for (final entry in prefs.getStringList(storageKey) ?? const <String>[]) {
      try {
        final meal = MealSummary.fromJson(
          jsonDecode(entry) as Map<String, dynamic>,
        );
        if (meal.id.isNotEmpty) saved.add(meal);
      } catch (_) {
        // Skip entries that cannot be read.
      }
    }
    return FavoritesService._(prefs, saved);
  }

  /// Newest first.
  List<MealSummary> get favorites => List.unmodifiable(_favorites);

  int get count => _favorites.length;

  bool isFavorite(String mealId) => _favorites.any((meal) => meal.id == mealId);

  /// Adds [meal] if it is not a favorite yet, otherwise removes it.
  /// Returns `true` when the meal is a favorite afterwards.
  Future<bool> toggle(MealSummary meal) async {
    if (isFavorite(meal.id)) {
      await remove(meal.id);
      return false;
    }
    _favorites.insert(0, meal);
    await _save();
    return true;
  }

  Future<void> remove(String mealId) async {
    _favorites.removeWhere((meal) => meal.id == mealId);
    await _save();
  }

  /// Puts a removed meal back at its old position (used for "undo").
  Future<void> restore(MealSummary meal, int index) async {
    if (isFavorite(meal.id)) return;
    _favorites.insert(index.clamp(0, _favorites.length), meal);
    await _save();
  }

  Future<void> clear() async {
    _favorites.clear();
    await _save();
  }

  Future<void> _save() async {
    notifyListeners();
    await _prefs.setStringList(
      storageKey,
      _favorites.map((meal) => jsonEncode(meal.toJson())).toList(),
    );
  }
}
