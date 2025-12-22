import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../helpers/db_helper.dart';
import '../helpers/backup_helper.dart';
import '../models/building.dart';
import 'add_building_screen.dart';
import 'building_detail_screen.dart';

class BuildingListScreen extends StatefulWidget {
  const BuildingListScreen({super.key});

  @override
  State<BuildingListScreen> createState() => _BuildingListScreenState();
}

class _BuildingListScreenState extends State<BuildingListScreen> {
  // Holds all buildings from DB
  List<Building> _allBuildings = [];
  // Holds filtered buildings based on search query
  List<Building> _filteredBuildings = [];
  
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  // Fetch data from database
  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final data = await DatabaseHelper.instance.getAllBuildings();
    setState(() {
      _allBuildings = data;
      _filteredBuildings = data; // Initially, show all
      _isLoading = false;
    });
  }

  // Filter functionality
  void _runFilter(String keyword) {
    List<Building> results = [];
    if (keyword.isEmpty) {
      // If search is empty, show all
      results = _allBuildings;
    } else {
      // Filter by name (case insensitive)
      results = _allBuildings
          .where((b) => b.name.toLowerCase().contains(keyword.toLowerCase()))
          .toList();
    }
    
    // Update the UI
    setState(() {
      _filteredBuildings = results;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buildings List'),
        actions: [
          // Backup & Restore Menu
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'backup') {
                await BackupHelper.exportBackup(context);
              } else if (value == 'restore') {
                // Show warning dialog before restore
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Warning'),
                    content: const Text('Restoring will replace all current data. Continue?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          BackupHelper.importBackup(context);
                        },
                        child: const Text('Restore', style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'backup',
                child: Row(children: [Icon(Icons.upload), SizedBox(width: 8), Text('Backup (Zip)')]),
              ),
              const PopupMenuItem(
                value: 'restore',
                child: Row(children: [Icon(Icons.download), SizedBox(width: 8), Text('Restore (Zip)')]),
              ),
            ],
          ),
        ],
      ),
      
      // Floating button to add new building
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddBuildingScreen()),
          );
          // Reload list if a new building was added
          if (result == true) _loadData();
        },
      ),

      body: Column(
        children: [
          // --- Search Bar ---
          Padding(
            padding: const EdgeInsets.all(10.0),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => _runFilter(value),
              decoration: InputDecoration(
                labelText: 'Search Buildings...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
            ),
          ),

          // --- Buildings List ---
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredBuildings.isEmpty
                    ? const Center(child: Text('No buildings found.'))
                    : ListView.builder(
                        itemCount: _filteredBuildings.length,
                        itemBuilder: (context, index) {
                          final building = _filteredBuildings[index];
                          final date = DateTime.parse(building.nextInspectionDate);

                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            elevation: 2,
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.blue.shade800,
                                child: Text(
                                  building.name.isNotEmpty ? building.name[0].toUpperCase() : '?',
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                              title: Text(
                                building.name,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                '${building.address}\nNext: ${DateFormat('yyyy-MM-dd').format(date)}',
                                style: const TextStyle(height: 1.5),
                              ),
                              isThreeLine: true,
                              onTap: () async {
                                // Navigate to details
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => BuildingDetailScreen(building: building),
                                  ),
                                );
                                // Refresh list on return (in case data changed)
                                _loadData();
                              },
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}