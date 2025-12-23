import 'dart:io';
import 'package:flutter/material.dart';
import 'package:task_compass/helpers/pdf_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  bool _allFixed = false;

  @override
  void initState() {
    super.initState();
    _refreshDefects();
  }

  void _refreshDefects() {
    setState(() {
      _defectsList = DatabaseHelper.instance.getDefectsForBuilding(widget.building.id!);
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

  // --- نمایش تاریخچه ---
  void _showHistoryDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(16),
          height: 400,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Inspection History", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const Divider(),
              Expanded(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: DatabaseHelper.instance.getHistoryForBuilding(widget.building.id!),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                    if (!snapshot.hasData || snapshot.data!.isEmpty) return const Center(child: Text("No history records yet.", style: TextStyle(color: Colors.grey)));

                    return ListView.builder(
                      itemCount: snapshot.data!.length,
                      itemBuilder: (ctx, index) {
                        final item = snapshot.data![index];
                        final dateStr = item['inspection_date'] ?? '';
                        final date = dateStr.isNotEmpty ? dateStr.split('T')[0] : 'Unknown';
                        
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 5),
                          child: ListTile(
                            leading: const CircleAvatar(backgroundColor: Colors.green, child: Icon(Icons.check, color: Colors.white, size: 20)),
                            title: Text("Completed: $date"),
                            subtitle: Text("Inspector: ${item['inspector_name'] ?? '-'}\n${item['summary'] ?? ''}"),
                            isThreeLine: true,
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
      },
    );
  }

  void _showCompleteDialog() async {
    final prefs = await SharedPreferences.getInstance();
    final inspectorName = prefs.getString('inspector_name') ?? 'Admin';

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Complete Inspection?'),
        content: Text('Inspector: $inspectorName\n\nArchive this inspection and schedule next for 5 years later?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () async {
              await DatabaseHelper.instance.completeInspection(widget.building.id!, inspectorName);
              if (mounted) {
                Navigator.pop(ctx);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Inspection Archived!')));
              }
            },
            child: const Text('Confirm', style: TextStyle(color: Colors.white)),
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
          IconButton(icon: const Icon(Icons.history), onPressed: _showHistoryDialog),
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: () async {
              final defects = await _defectsList;
              if (defects.isNotEmpty) {
                await PdfHelper.generateReport(widget.building, defects);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No defects to report.')));
              }
            },
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          // افزودن ایراد جدید
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (ctx) => AddDefectScreen(buildingId: widget.building.id!)),
          );
          if (result == true) _refreshDefects();
        },
        child: const Icon(Icons.add_a_photo),
      ),

      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: _allFixed ? Colors.green.shade100 : Colors.orange.shade100,
            child: Row(
              children: [
                Icon(_allFixed ? Icons.verified : Icons.warning, color: _allFixed ? Colors.green : Colors.orange[800], size: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_allFixed ? "Ready to Complete" : "Open Defects", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text("Next: ${widget.building.nextInspectionDate.split('T')[0]}"),
                    ],
                  ),
                ),
                if (_allFixed)
                  ElevatedButton(
                    onPressed: _showCompleteDialog,
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                    child: const Text("Complete", style: TextStyle(color: Colors.white)),
                  ),
              ],
            ),
          ),

          Expanded(
            child: FutureBuilder<List<Defect>>(
              future: _defectsList,
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                if (snapshot.data!.isEmpty) return const Center(child: Text("No defects found."));

                return ListView.builder(
                  itemCount: snapshot.data!.length,
                  itemBuilder: (ctx, index) {
                    final defect = snapshot.data![index];
                    
                    return Dismissible(
                      key: Key(defect.id.toString()),
                      direction: DismissDirection.endToStart,
                      background: Container(color: Colors.red, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), child: const Icon(Icons.delete, color: Colors.white)),
                      onDismissed: (direction) async {
                        await DatabaseHelper.instance.deleteDefect(defect.id!);
                        _refreshDefects();
                      },
                      child: Card(
                        color: defect.isFixed == 1 ? Colors.grey.shade100 : Colors.white,
                        child: ListTile(
                          // عکس کوچک
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: defect.photoPaths.isNotEmpty
                                ? Image.file(File(defect.photoPaths[0]), width: 50, height: 50, fit: BoxFit.cover, errorBuilder: (_,__,___)=> const Icon(Icons.error))
                                : const Icon(Icons.warning_amber_rounded, size: 40, color: Colors.grey),
                          ),
                          
                          // عنوان و توضیحات
                          title: Text(defect.title, style: TextStyle(decoration: defect.isFixed == 1 ? TextDecoration.lineThrough : null)),
                          subtitle: Text(defect.description, maxLines: 1, overflow: TextOverflow.ellipsis),
                          
                          // *** قابلیت کلیک برای ویرایش ***
                          onTap: () async {
                             final result = await Navigator.push(
                               context, 
                               MaterialPageRoute(
                                 builder: (ctx) => AddDefectScreen(
                                   buildingId: widget.building.id!, 
                                   defect: defect // پاس دادن ایراد برای پر کردن فرم
                                 )
                               )
                             );
                             if (result == true) _refreshDefects();
                          },
                          
                          // چک باکس وضعیت
                          trailing: Checkbox(
                            value: defect.isFixed == 1,
                            activeColor: Colors.green,
                            onChanged: (bool? value) async {
                              await DatabaseHelper.instance.toggleDefectStatus(defect.id!, defect.isFixed);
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