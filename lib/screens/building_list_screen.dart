import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:task_compass/helpers/db_helper.dart';
import 'package:task_compass/models/building.dart';
import 'package:task_compass/screens/add_building_screen.dart';
import 'package:task_compass/screens/building_detail_screen.dart';

class BuildingListScreen extends StatefulWidget {
  const BuildingListScreen({super.key});

  @override
  State<BuildingListScreen> createState() => _BuildingListScreenState();
}

class _BuildingListScreenState extends State<BuildingListScreen> {
  late Future<List<Building>> _buildingsList;

  @override
  void initState() {
    super.initState();
    _refreshBuildings();
  }

  void _refreshBuildings() {
    setState(() {
      _buildingsList = DatabaseHelper.instance.getAllBuildings();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buildings')),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddBuildingScreen()),
          );
          if (result == true) {
            _refreshBuildings();
          }
        },
      ),

      body: FutureBuilder<List<Building>>(
        future: _buildingsList,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No buildings found.'));
          }

          return ListView.builder(
            itemCount: snapshot.data!.length,
            itemBuilder: (context, index) {
              final building = snapshot.data![index];
              final date = DateTime.parse(building.nextInspectionDate);

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.blueGrey,
                    child: Icon(
                      Icons.business,
                      color: const Color.fromARGB(255, 214, 25, 25),
                    ),
                  ),
                  title: Text(
                    building.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(building.address),
                      Text(
                        'Next Inspection: ${DateFormat('yyyy-MM-dd').format(date)}',
                        style: TextStyle(color: Colors.red[700], fontSize: 12),
                      ),
                    ],
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            BuildingDetailScreen(building: building),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
