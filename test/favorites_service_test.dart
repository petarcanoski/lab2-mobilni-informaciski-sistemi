import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:recipes/models/meal_summary.dart';
import 'package:recipes/services/favorites_service.dart';

import 'test_data.dart';

const handi = MealSummary(
  id: '52795',
  name: 'Chicken Handi',
  thumbnailUrl: 'https://example.com/52795.jpg',
);
const couscous = MealSummary(
  id: '52850',
  name: 'Chicken Couscous',
  thumbnailUrl: 'https://example.com/52850.jpg',
);

void main() {
  test('MealSummary survives a toJson/fromJson round trip', () {
    final copy = MealSummary.fromJson(handi.toJson());

    expect(copy.id, handi.id);
    expect(copy.name, handi.name);
    expect(copy.thumbnailUrl, handi.thumbnailUrl);
  });

  test('toggle adds and removes a favorite and notifies listeners', () async {
    final favorites = await fakeFavorites();
    var notifications = 0;
    favorites.addListener(() => notifications++);

    expect(await favorites.toggle(handi), isTrue);
    expect(favorites.isFavorite(handi.id), isTrue);
    expect(favorites.count, 1);

    expect(await favorites.toggle(handi), isFalse);
    expect(favorites.isFavorite(handi.id), isFalse);
    expect(favorites.favorites, isEmpty);
    expect(notifications, 2);
  });

  test('newest favorite comes first', () async {
    final favorites = await fakeFavorites();

    await favorites.toggle(handi);
    await favorites.toggle(couscous);

    expect(favorites.favorites.map((m) => m.id), [couscous.id, handi.id]);
  });

  test('favorites are saved and loaded again after a restart', () async {
    final favorites = await fakeFavorites();
    await favorites.toggle(handi);
    await favorites.toggle(couscous);

    // A new service reading the same storage = the app was restarted.
    final reloaded = FavoritesService(await SharedPreferences.getInstance());

    expect(reloaded.favorites.map((m) => m.name), [
      'Chicken Couscous',
      'Chicken Handi',
    ]);
  });

  test('restore puts a removed favorite back in its place (undo)', () async {
    final favorites = await fakeFavorites([couscous, handi]);

    await favorites.remove(couscous.id);
    expect(favorites.favorites.map((m) => m.id), [handi.id]);

    await favorites.restore(couscous, 0);
    expect(favorites.favorites.map((m) => m.id), [couscous.id, handi.id]);

    // Restoring something that is already a favorite does nothing.
    await favorites.restore(couscous, 1);
    expect(favorites.count, 2);
  });

  test('clear removes everything', () async {
    final favorites = await fakeFavorites([couscous, handi]);

    await favorites.clear();

    expect(favorites.favorites, isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(FavoritesService.storageKey), isEmpty);
  });

  test('ignores corrupt saved entries', () async {
    SharedPreferences.setMockInitialValues({
      FavoritesService.storageKey: ['not json', '{"idMeal":"1","strMeal":"A"}'],
    });

    final favorites = FavoritesService(await SharedPreferences.getInstance());

    expect(favorites.favorites.map((m) => m.id), ['1']);
  });
}
