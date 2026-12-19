import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/categories_screen.dart';
import 'services/favorites_scope.dart';
import 'services/favorites_service.dart';
import 'services/firebase_service.dart';
import 'services/meal_api_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await FirebaseService.init();

  final prefs = await SharedPreferences.getInstance();
  final favorites = FavoritesService(prefs);

  runApp(MyApp(favorites: favorites));
}

class MyApp extends StatelessWidget {
  final FavoritesService favorites;

  /// Optional so tests can run the whole app against a fake API.
  final MealApiService? service;

  const MyApp({super.key, required this.favorites, this.service});

  @override
  Widget build(BuildContext context) {
    return FavoritesScope(
      favorites: favorites,
      child: MaterialApp(
        title: 'Рецепти',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepOrange)),
        home: CategoriesScreen(service: service),
      ),
    );
  }
}
