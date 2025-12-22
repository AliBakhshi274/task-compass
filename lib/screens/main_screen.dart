import 'package:flutter/material.dart';
import 'building_list_screen.dart';
import 'calendar_screen.dart';
import 'deadlines_screen.dart';
import 'notes_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const CalendarScreen(), // 0
    const BuildingListScreen(), // 1
    const DeadlinesScreen(), // 2
    const NotesScreen(), // 3
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onItemTapped,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.calendar_month),
            label: 'Calendar',
          ),
          NavigationDestination(icon: Icon(Icons.business), label: 'Buildings'),
          NavigationDestination(
            icon: Icon(Icons.warning_amber_rounded),
            label: 'Deadlines',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book),
            label: 'Notes',
          ),
        ],
      ),
    );
  }
}
