import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:task_compass/helpers/db_helper.dart';
import 'package:task_compass/helpers/notification_helper.dart';
import 'package:task_compass/models/building.dart';

class AddBuildingScreen extends StatefulWidget {
  final Building? building;

  const AddBuildingScreen({super.key, this.building});

  @override
  State<AddBuildingScreen> createState() => _AddBuildingScreenState();
}

class _AddBuildingScreenState extends State<AddBuildingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _typeController = TextEditingController();
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    if (widget.building != null) {
      _nameController.text = widget.building!.name;
      _addressController.text = widget.building!.address;
      _typeController.text = widget.building!.type;
      _selectedDate = DateTime.parse(widget.building!.nextInspectionDate);
    }
  }

  void _presentDatePicker() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime(2050),
    );
    if (pickedDate == null) return;

    if (!mounted) return;

    setState(() {
      _selectedDate = pickedDate;
    });
  }

  void _saveBuilding() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a next inspection date')),
      );
      return;
    }

    final building = Building(
      id: widget.building?.id,
      name: _nameController.text,
      address: _addressController.text,
      type: _typeController.text,
      nextInspectionDate: _selectedDate!.toIso8601String(),
    );

    int buildingId;

    if (widget.building == null) {
      buildingId = await DatabaseHelper.instance.createBuilding(building);
    } else {
      buildingId = widget.building!.id!;
      await DatabaseHelper.instance.updateBuilding(building);
    }

    // Set initial / updated notification
    await NotificationHelper.scheduleBuildingInspection(
      buildingId: buildingId,
      buildingName: _nameController.text,
      inspectionDate: _selectedDate!,
    );

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.building == null ? 'New Building' : 'Edit Building'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Building Name'),
                validator: (value) =>
                    value!.isEmpty ? 'This field must be filled!' : null,
              ),
              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(labelText: 'Address'),
                validator: (value) =>
                    value!.isEmpty ? 'This field must be filled!' : null,
              ),
              TextFormField(
                controller: _typeController,
                decoration: const InputDecoration(
                  labelText: 'Type (Hospital, Hotel, etc.)',
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _selectedDate == null
                          ? 'No Date Chosen!'
                          : 'Next Inspection: ${DateFormat('yyyy-MM-dd').format(_selectedDate!)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  TextButton(
                    onPressed: _presentDatePicker,
                    child: const Text(
                      'Choose Date',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              ElevatedButton.icon(
                onPressed: _saveBuilding,
                icon: const Icon(Icons.save),
                label: const Text('Save Building'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15.0),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
