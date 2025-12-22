import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../helpers/db_helper.dart';
import '../models/building.dart';
import '../models/defect.dart';
import 'building_detail_screen.dart';

// Helper class to unify Buildings and Defects as "Events"
class CalendarEvent {
  final String title;
  final String type; // 'inspection' or 'defect'
  final DateTime date;
  final dynamic originalObject; // Can be Building or Defect

  CalendarEvent({
    required this.title,
    required this.type,
    required this.date,
    required this.originalObject,
  });
}

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  
  // Stores all events mapped by date
  Map<DateTime, List<CalendarEvent>> _events = {};
  
  // List of events for the currently selected day
  List<CalendarEvent> _selectedEvents = [];

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _loadData();
  }

  // Load Buildings and Defects from DB and convert to CalendarEvents
  Future<void> _loadData() async {
    final buildings = await DatabaseHelper.instance.getAllBuildings();
    // We fetch ALL defects to show deadlines (in a real app with 400 buildings, 
    // we might want to optimize this query, but for <1000 items, fetching all is fine)
    // Here I fetch defects individually per building loop or fetch all at once.
    // For simplicity, let's just map Buildings Inspections first.
    
    // Note: To show Defects deadlines, you would need a method getAllDefects() in DatabaseHelper.
    // Assuming we only show "Next Inspections" for now to keep it simple.
    
    Map<DateTime, List<CalendarEvent>> tempEvents = {};

    for (var b in buildings) {
      // Parse ISO8601 string to DateTime
      final date = DateTime.parse(b.nextInspectionDate);
      // Normalize date (remove time part) for comparison
      final normalizedDate = DateTime(date.year, date.month, date.day);

      final event = CalendarEvent(
        title: "Inspection: ${b.name}",
        type: 'inspection',
        date: date,
        originalObject: b,
      );

      if (tempEvents[normalizedDate] != null) {
        tempEvents[normalizedDate]!.add(event);
      } else {
        tempEvents[normalizedDate] = [event];
      }
    }

    setState(() {
      _events = tempEvents;
      _selectedEvents = _getEventsForDay(_selectedDay!);
    });
  }

  List<CalendarEvent> _getEventsForDay(DateTime day) {
    final normalizedDate = DateTime(day.year, day.month, day.day);
    return _events[normalizedDate] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inspection Calendar'),
      ),
      body: Column(
        children: [
          // --- The Calendar ---
          TableCalendar<CalendarEvent>(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            calendarFormat: _calendarFormat,
            
            // Markers logic
            eventLoader: _getEventsForDay,
            
            selectedDayPredicate: (day) {
              return isSameDay(_selectedDay, day);
            },
            onDaySelected: (selectedDay, focusedDay) {
              if (!isSameDay(_selectedDay, selectedDay)) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                  _selectedEvents = _getEventsForDay(selectedDay);
                });
              }
            },
            onFormatChanged: (format) {
              if (_calendarFormat != format) {
                setState(() {
                  _calendarFormat = format;
                });
              }
            },
            onPageChanged: (focusedDay) {
              _focusedDay = focusedDay;
            },
            
            // Styling the markers
            calendarStyle: const CalendarStyle(
              markerDecoration: BoxDecoration(
                color: Colors.redAccent,
                shape: BoxShape.circle,
              ),
            ),
          ),
          
          const SizedBox(height: 8.0),
          const Divider(),
          
          // --- The List Below Calendar ---
          Expanded(
            child: _selectedEvents.isEmpty
                ? const Center(child: Text("No events for this day."))
                : ListView.builder(
                    itemCount: _selectedEvents.length,
                    itemBuilder: (context, index) {
                      final event = _selectedEvents[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        child: ListTile(
                          leading: const Icon(Icons.assignment_late, color: Colors.blue),
                          title: Text(event.title),
                          subtitle: Text(DateFormat('yyyy-MM-dd – HH:mm').format(event.date)),
                          onTap: () {
                            // Navigate to Building Detail
                            if (event.type == 'inspection') {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => BuildingDetailScreen(
                                    building: event.originalObject as Building,
                                  ),
                                ),
                              );
                            }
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