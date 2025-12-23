import 'dart:io';
import 'package:flutter/material.dart';
import '../helpers/db_helper.dart';
import '../models/building.dart';
import '../models/defect.dart';
import 'add_defect_screen.dart';

class BuildingDetailScreen extends StatefulWidget {
  final Building building;
  const BuildingDetailScreen({super.key, required this.building});

  @override
  State<BuildingDetailScreen> createState() => _BuildingDetailScreenState();
}

class _BuildingDetailScreenState extends State<BuildingDetailScreen> {
  late Future<List<Defect>> _defectsList;

  // Variable to track if all defects are fixed
  bool _allFixed = false;

  @override
  void initState() {
    super.initState();
    _refreshDefects();
  }

  void _refreshDefects() {
    setState(() {
      _defectsList = DatabaseHelper.instance.getDefectsForBuilding(
        widget.building.id!,
      );
      _defectsList.then((list) {
        if (list.isEmpty) {
          setState(() => _allFixed = true);
        } else {
          final hasOpenDefect = list.any((d) => d.isFixed == 0);
          setState(() => _allFixed = !hasOpenDefect);
        }
      });
    });
  }

  // Confirmation dialog for completing inspection
  void _showCompleteDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Complete Inspection?'),
        content: const Text(
          'Are all defects fixed?\n'
          'Confirming will schedule the next inspection for 5 years later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () async {
              await DatabaseHelper.instance.completeInspection(
                widget.building.id!,
              );
              Navigator.pop(ctx); // Close dialog
              Navigator.pop(context); // Close screen and return to list
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Inspection completed. Next date scheduled.'),
                ),
              );
            },
            child: const Text(
              'Confirm & Schedule Next',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.building.name),
        actions: [
          // PDF button
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: () async {
              final defects = await _defectsList;
              if (defects.isNotEmpty) {
                // await PdfHelper.generateReport(widget.building, defects);
              }
            },
          ),
        ],
      ),

      // Floating button to add a defect
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (ctx) =>
                  AddDefectScreen(buildingId: widget.building.id!),
            ),
          );
          if (result == true) _refreshDefects();
        },
        child: const Icon(Icons.add_a_photo),
      ),

      body: Column(
        children: [
          // Overall status section
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: _allFixed ? Colors.green.shade100 : Colors.orange.shade100,
            child: Row(
              children: [
                Icon(
                  _allFixed ? Icons.verified : Icons.pending_actions,
                  color: _allFixed ? Colors.green : Colors.orange[800],
                  size: 30,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _allFixed
                            ? "Status: Ready to Complete"
                            : "Status: Open Defects Present",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        "Current Next Inspection: ${widget.building.nextInspectionDate.split('T')[0]}",
                      ),
                    ],
                  ),
                ),
                if (_allFixed)
                  ElevatedButton(
                    onPressed: _showCompleteDialog,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                    ),
                    child: const Text("Complete Inspection"),
                  ),
              ],
            ),
          ),

          Expanded(
            child: FutureBuilder<List<Defect>>(
              future: _defectsList,
              builder: (context, snapshot) {
                if (!snapshot.hasData)
                  return const Center(child: CircularProgressIndicator());

                return ListView.builder(
                  itemCount: snapshot.data!.length,
                  itemBuilder: (ctx, index) {
                    final defect = snapshot.data![index];
                    return Dismissible(
                      key: Key(defect.id.toString()),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Colors.red,
                        alignment: Alignment.centerRight,
                        child: Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (direction) async {
                        await DatabaseHelper.instance.deleteDefect(defect.id!);
                        // رفرش لیست ایرادات
                        _refreshDefects();
                      },
                      child: Card(
                        color: defect.isFixed == 1
                            ? Colors.grey.shade100
                            : Colors.white,
                        child: ListTile(
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: Image.file(
                              File(defect.photoPath),
                              width: 50,
                              height: 50,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  const Icon(Icons.error),
                            ),
                          ),
                          title: Text(
                            defect.title,
                            style: TextStyle(
                              decoration: defect.isFixed == 1
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: defect.isFixed == 1
                                  ? Colors.grey
                                  : Colors.black,
                            ),
                          ),
                          subtitle: Text(defect.description),
                          trailing: Checkbox(
                            value: defect.isFixed == 1,
                            activeColor: Colors.green,
                            onChanged: (bool? value) async {
                              await DatabaseHelper.instance.toggleDefectStatus(
                                defect.id!,
                                defect.isFixed,
                              );
                              _refreshDefects();
                            },
                          ),
                        ),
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
