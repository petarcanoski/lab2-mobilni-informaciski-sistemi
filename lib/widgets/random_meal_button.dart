import 'package:material_ui/material_ui.dart';

import '../screens/meal_detail_screen.dart';
import '../services/meal_api_service.dart';

/// AppBar action that fetches `random.php` and opens the full recipe.
class RandomMealButton extends StatefulWidget {
  final MealApiService service;

  const RandomMealButton({super.key, required this.service});

  @override
  State<RandomMealButton> createState() => _RandomMealButtonState();
}

class _RandomMealButtonState extends State<RandomMealButton> {
  bool _loading = false;

  Future<void> _openRandomMeal() async {
    setState(() => _loading = true);
    try {
      final meal = await widget.service.getRandomMeal();
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              MealDetailScreen.loaded(meal: meal, label: 'Рецепт на денот'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Случајниот рецепт не може да се вчита. $error'),
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(14),
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: Colors.white,
          ),
        ),
      );
    }

    return IconButton(
      tooltip: 'Рецепт на денот',
      icon: const Icon(Icons.casino_outlined),
      onPressed: _openRandomMeal,
    );
  }
}
