import 'package:flutter/material.dart';

import 'screens/onboarding/onboarding_screen.dart';
import 'repositories/local_onboarding_repository.dart';
import 'models/onboarding_data.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      // Builder gives us a `context` that sits *inside* the Navigator
      // MaterialApp creates, so Navigator.of(context) works below.
      // (MyApp's own build(context) is a level too high for that.)
      home: Builder(
        builder: (context) {
          return OnboardingScreen(
            repository: LocalOnboardingRepository(),
            onComplete: (OnboardingData data) {
              debugPrint('Onboarding complete: ${data.artistName}');

              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (_) =>
                      const MyHomePage(title: 'Flutter Demo Home Page'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _counter = 0;

  void _incrementCounter() {
    setState(() {
      _counter++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('You have pushed the button this many times:'),
            Text(
              '$_counter',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _incrementCounter,
        tooltip: 'Increment',
        child: const Icon(Icons.add),
      ),
    );
  }
}