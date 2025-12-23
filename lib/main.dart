import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';

void main() {
  runApp(const WorkMasterApp());
}

class WorkMasterApp extends StatelessWidget {
  const WorkMasterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Work Master',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}