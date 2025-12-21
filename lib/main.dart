import 'helpers/db_helper.dart';
import 'models/building.dart';
import 'screens/building_list_screen.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const TaskCompassApp());
}

class TaskCompassApp extends StatelessWidget {
  const TaskCompassApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TaskCompass',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,

      ),
      home: const BuildingListScreen(),
    );
  }
}
  
/*
class TestDBPage extends StatelessWidget {
  const TestDBPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Database Test")),
      body: Center(
        child: ElevatedButton(
          onPressed: () async {
            // create a new building and save it to the database
            final newBuilding = Building(
              name: "Hotel Test Berlin",
              address: "Alexanderplatz 1",
              type: "Hotel",
              nextInspectionDate: DateTime.now()
                  .add(const Duration(days: 30))
                  .toIso8601String(),
            );

            // database operation to save the building
            await DatabaseHelper.instance.createBuilding(newBuilding);
            print("Building saved!");

            // retrieve all buildings and print their count
            final buildings = await DatabaseHelper.instance.getAllBuildings();
            print("Total buildings: ${buildings.length}");
            for (var b in buildings) {
              print("${b.name} - ${b.nextInspectionDate}");
            }
          },
          child: const Text("Add Dummy Building & Check Logs"),
        ),
      ),
    );
  }
}
*/
