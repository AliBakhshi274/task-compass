import 'dart:io';

import 'package:flutter/material.dart';
import 'package:task_compass/helpers/db_helper.dart';
import 'package:task_compass/helpers/pdf_helper.dart';
import 'package:task_compass/models/building.dart';
import 'package:task_compass/models/defect.dart';
import 'package:task_compass/screens/add_defect_screen.dart';

class BuildingDetailScreen extends StatefulWidget {
  final Building building;

  const BuildingDetailScreen({super.key, required this.building});

  @override
  State<BuildingDetailScreen> createState() => _BuildingDetailScreenState();
}

class _BuildingDetailScreenState extends State<BuildingDetailScreen> {
  late Future<List<Defect>> _defectsList;

  @override
  void initState() {
    super.initState();
    _refreshDefects();
  }

  void _refreshDefects() {
    setState(() {
      _defectsList = DatabaseHelper.instance.getDefectsByBuildingId(
        widget.building.id!,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.building.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            tooltip: 'Generate Report',
            onPressed: () async {
              final defects = await _defectsList;
              if (defects.isNotEmpty) {
                await PdfHelper.generateReport(widget.building, defects);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('No defects to generate report.')),
                );
              }
            },
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          // Navigate to AddDefectScreen and wait for result
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  AddDefectScreen(buildingId: widget.building.id!),
            ),
          );
          if (result == true) _refreshDefects();
        },
        label: const Text('Add Defect'),
        icon: const Icon(Icons.warning_amber_rounded),
        backgroundColor: Colors.redAccent,
      ),

      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(10),
            color: Colors.blue[50],
            child: Padding(
              padding: const EdgeInsets.all(15.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Address: ${widget.building.address}',
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Next Inspection: ${widget.building.nextInspectionDate.split('T')[0]}',
                  ),
                ],
              ),
            ),
          ),

          const Divider(),

          Expanded(
            child: FutureBuilder<List<Defect>>(
              future: _defectsList,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('No defects found.'));
                }

                return ListView.builder(
                  itemCount: snapshot.data!.length,
                  itemBuilder: (context, index) {
                    final defect = snapshot.data![index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: Image.file(
                            File(defect.photoPath),
                            width: 50,
                            height: 50,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Icon(Icons.broken_image),
                          ),
                        ),
                        title: Text(
                          defect.title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text('Due: ${defect.deadline.split('T')[0]}'),
                        trailing: Icon(
                          defect.isFixed == 1
                              ? Icons.check_circle
                              : Icons.error,
                          color: defect.isFixed == 1
                              ? Colors.green
                              : Colors.red,
                        ),
                        onTap: () {
                          // Handle defect tap if needed
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
