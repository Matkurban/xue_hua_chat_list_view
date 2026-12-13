import 'package:material_ui/material_ui.dart';

import 'package:chat_list_view/chat_list_view.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final calculator = Calculator();
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Package example app')),
        body: Center(
          child: Text('Calculator addOne(2) = ${calculator.addOne(2)}'),
        ),
      ),
    );
  }
}
