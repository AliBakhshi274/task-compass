import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:task_compass/helpers/backup_helper.dart';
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
      appBar: AppBar(
        title: const Text('Buildings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.backup),
            tooltip: 'Backup Database',
            onPressed: () async {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Creating backup...')),
              );
              await BackupHelper.createAndShareBackup(context);
            },
          ),
          
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'backup') {
                await BackupHelper.exportBackup(context);
              } else if (value == 'restore') {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text('backup warning!!!'),
                    content: Text(
                      'Restoring a backup will overwrite your current data. Are you sure you want to proceed?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          BackupHelper.importBackup(context);
                        },
                        child: Text(
                          'Restore Backup',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                );
              }
            },
            itemBuilder: (BuildContext context) {
              return [
                const PopupMenuItem(
                  value: 'backup',
                  child: Row(
                    children: [
                      Icon(Icons.upload),
                      SizedBox(width: 10),
                      Text('Backup (Export)'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'restore',
                  child: Row(
                    children: [
                      Icon(Icons.download),
                      SizedBox(width: 10),
                      Text('Restore (Import)'),
                    ],
                  ),
                ),
              ];
            },
          ),
        ],
      ),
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
