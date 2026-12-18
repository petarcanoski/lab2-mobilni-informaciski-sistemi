import 'package:material_ui/material_ui.dart';

const String studentIndex = '233053';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Рецепти',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepOrange)),
      home: Scaffold(
        appBar: AppBar(title: const Text('Рецепти - $studentIndex')),
        body: const Center(child: Text('Наскоро...')),
      ),
    );
  }
}
