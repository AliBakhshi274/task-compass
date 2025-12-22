import 'package:flutter/material.dart';
import 'screens/main_screen.dart'; // Import the new MainScreen

void main() {
  runApp(const TaskCompassApp());
}

class TaskCompassApp extends StatelessWidget {
  const TaskCompassApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Task Compass',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const MainScreen(), // Changed to MainScreen
    );
  }
}