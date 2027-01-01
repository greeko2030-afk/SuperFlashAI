import 'package:flutter/material.dart';

void main() => runApp(const SuperflashApp());

class SuperflashApp extends StatelessWidget {
  const SuperflashApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Superflash',
      theme: ThemeData(colorSchemeSeed: Colors.deepPurple),
      home: Scaffold(
        appBar: AppBar(title: const Text('Superflash')),
        body: const Center(child: Text('Step 1 ready')),
      ),
    );
  }
}
