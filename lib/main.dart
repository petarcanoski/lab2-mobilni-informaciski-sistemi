import 'package:material_ui/material_ui.dart';

import 'screens/categories_screen.dart';
import 'services/meal_api_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  /// Optional so tests can run the whole app against a fake API.
  final MealApiService? service;

  const MyApp({super.key, this.service});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Рецепти',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepOrange)),
      home: CategoriesScreen(service: service),
    );
  }
}
