import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../helpers/db_helper.dart';

class DeadlinesScreen extends StatefulWidget {
  const DeadlinesScreen({super.key});

  @override
  State<DeadlinesScreen> createState() => _DeadlinesScreenState();
}

class _DeadlinesScreenState extends State<DeadlinesScreen> {
  late Future<List<Map<String, dynamic>>> _deadlinesList;

  @override
  void initState() {
    super.initState();
    _refreshList();
  }

  void _showDescription(BuildContext context, String? description) {
    if (description == null || description.trim().isEmpty) return;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Description'),
        content: SingleChildScrollView(child: Text(description)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // Reload data from database
  void _refreshList() {
    setState(() {
      _deadlinesList = DatabaseHelper.instance
          .getAllOpenDefectsWithBuildingName();
    });
  }

  // Determine card color based on deadline urgency
  Color _getUrgencyColor(String deadlineStr) {
    final deadline = DateTime.parse(deadlineStr);
    final now = DateTime.now();
    // Calculate difference in days
    final difference = deadline.difference(now).inDays;

    if (difference < 0) {
      // Deadline passed: Red (High Alert)
      return Colors.red.shade100;
    } else if (difference <= 7) {
      // Deadline is within next 7 days: Orange (Warning)
      return Colors.orange.shade100;
    } else {
      // Deadline is far: White (Normal)
      return Colors.white;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Open Deadlines'),
        backgroundColor: Colors.redAccent,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _deadlinesList,
        builder: (context, snapshot) {
          // Loading state
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          // Empty state
          else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 80,
                    color: Colors.green,
                  ),
                  SizedBox(height: 10),
                  Text('No open defects! Good job.'),
                ],
              ),
            );
          }

          // List of defects
          return ListView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: snapshot.data!.length,
            itemBuilder: (context, index) {
              final item = snapshot.data![index];
              final date = DateTime.parse(item['deadline']);
              final now = DateTime.now();
              final daysLeft = date.difference(now).inDays;

              // Helper text for status (e.g., "5 days left" or "2 days overdue")
              String timeStatus;
              Color timeColor;

              if (daysLeft < 0) {
                timeStatus = "${daysLeft.abs()} days overdue!";
                timeColor = Colors.red[900]!;
              } else if (daysLeft == 0) {
                timeStatus = "Due TODAY!";
                timeColor = Colors.orange[900]!;
              } else {
                timeStatus = "$daysLeft days left";
                timeColor = Colors.black87;
              }

              return Card(
                elevation: 2,
                color: _getUrgencyColor(item['deadline']),
                child: InkWell(
                  onTap: () {
                    // optional
                  },
                  onLongPress: () {
                    _showDescription(context, item['description']);
                  },
                  onSecondaryTap: () {
                    _showDescription(context, item['description']);
                  },
                  child: ListTile(
                    leading: item['photo_path'] != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: Image.file(
                              File(item['photo_path']),
                              width: 50,
                              height: 50,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  const Icon(Icons.error),
                            ),
                          )
                        : const Icon(Icons.warning),

                    title: Text(
                      item['title'],
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),

                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Building: ${item['building_name']}",
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),

                        if (item['description'] != null &&
                            item['description'].toString().trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.notes, size: 14),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    item['description'],
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),

                        Text(
                          Platform.isAndroid || Platform.isIOS
                              ? 'Long press to view full desc'
                              : 'Right click to view full desc',
                          style: const TextStyle(
                            fontSize: 9,
                            color: Colors.black45,
                          ),
                        ),
                      ],
                    ),

                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          DateFormat('yyyy-MM-dd').format(date),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          timeStatus,
                          style: TextStyle(
                            color: timeColor,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );

              // return Card(
              //   elevation: 2,
              //   // Set color dynamically
              //   color: _getUrgencyColor(item['deadline']),
              //   child: ListTile(
              //     // Thumbnail Image
              //     leading: item['photo_path'] != null
              //         ? ClipRRect(
              //             borderRadius: BorderRadius.circular(4),
              //             child: Image.file(
              //               File(item['photo_path']),
              //               width: 50,
              //               height: 50,
              //               fit: BoxFit.cover,
              //               // Handle missing image file
              //               errorBuilder: (_, __, ___) =>
              //                   const Icon(Icons.error),
              //             ),
              //           )
              //         : const Icon(Icons.warning),

              //     title: Text(
              //       item['title'],
              //       style: const TextStyle(fontWeight: FontWeight.bold),
              //     ),

              //     subtitle: Column(
              //       crossAxisAlignment: CrossAxisAlignment.start,
              //       children: [
              //         Text(
              //           "Building: ${item['building_name']}",
              //           style: const TextStyle(fontWeight: FontWeight.w600),
              //         ),

              //         if (item['description'] != null &&
              //             item['description'].toString().trim().isNotEmpty)
              //           Padding(
              //             padding: const EdgeInsets.only(top: 4),
              //             child: Row(
              //               crossAxisAlignment: CrossAxisAlignment.start,
              //               children: [
              //                 const Icon(
              //                   Icons.notes,
              //                   size: 14,
              //                   color: Colors.black54,
              //                 ),
              //                 const SizedBox(width: 4),
              //                 Expanded(
              //                   child: Text(
              //                     item['description'],
              //                     maxLines: 2,
              //                     overflow: TextOverflow.ellipsis,
              //                     style: const TextStyle(
              //                       fontSize: 13,
              //                       color: Colors.black87,
              //                       height: 1.3,
              //                     ),
              //                   ),
              //                 ),
              //               ],
              //             ),
              //           ),
              //         const Text(
              //           'Long press to view full description',
              //           style: TextStyle(fontSize: 11, color: Colors.black45),
              //         ),
              //       ],
              //     ),

              //     // Date and Status on the right
              //     trailing: Column(
              //       mainAxisAlignment: MainAxisAlignment.center,
              //       crossAxisAlignment: CrossAxisAlignment.end,
              //       children: [
              //         Text(
              //           DateFormat('yyyy-MM-dd').format(date),
              //           style: const TextStyle(fontWeight: FontWeight.bold),
              //         ),
              //         Text(
              //           timeStatus,
              //           style: TextStyle(
              //             color: timeColor,
              //             fontSize: 12,
              //             fontWeight: FontWeight.bold,
              //           ),
              //         ),
              //       ],
              //     ),
              //     onTap: () {
              //       // Later: Navigate to defect edit screen
              //     },
              //     onLongPress: () {
              //       showDialog(
              //         context: context,
              //         builder: (_) => AlertDialog(
              //           title: const Text('Description'),
              //           content: Text(item['description']),
              //           actions: [
              //             TextButton(
              //               onPressed: () => Navigator.pop(context),
              //               child: const Text('Close'),
              //             ),
              //           ],
              //         ),
              //       );
              //     },
              //   ),
              // );
            },
          );
        },
      ),
    );
  }
}
