import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:task_compass/helpers/db_helper.dart';
import 'package:task_compass/models/defect.dart';

class AddDefectScreen extends StatefulWidget {
  final int buildingId;

  const AddDefectScreen({super.key, required this.buildingId});

  @override
  State<AddDefectScreen> createState() => _AddDefectScreenState();
}

class _AddDefectScreenState extends State<AddDefectScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  // keep track of selected image
  File? _storedImage;
  DateTime? _selectedDate;

  // Method to take picture using device camera
  // Future<void> _takePicture() async {
  //   final picker = ImagePicker();
  //   final imageFile = await picker.pickImage(
  //     source: ImageSource.camera,
  //     maxWidth: 600,
  //   );

  //   if (imageFile == null) return; // user cancelled

  //   final appDir = await getApplicationDocumentsDirectory();
  //   final fileName = path.basename(imageFile.path);
  //   final savedImage = await File(
  //     imageFile.path,
  //   ).copy('${appDir.path}/$fileName');_pick

  //   setState(() {
  //     _storedImage = savedImage;
  //   });
  // }
  Future<void> _showImageSourceDialog() async {
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Take a photo'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo),
                title: const Text('Choose from gallery'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();

    final imageFile = await picker.pickImage(source: source, maxWidth: 800);

    if (imageFile == null) return;

    final appDir = await getApplicationDocumentsDirectory();

    final imagesDir = Directory('${appDir.path}/defect_images');
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }

    final fileName =
        '${DateTime.now().millisecondsSinceEpoch}_${path.basename(imageFile.path)}';

    final savedImage = await File(
      imageFile.path,
    ).copy('${imagesDir.path}/$fileName');

    setState(() {
      _storedImage = savedImage;
    });
  }

  void _presentDatePicker() {
    showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(
        const Duration(days: 365 * 10),
      ), // 10 years from now
    ).then((pickedDate) {
      if (pickedDate == null) return;
      setState(() {
        _selectedDate = pickedDate;
      });
    });
  }

  void _saveDefect() async {
    if (_formKey.currentState!.validate()) {
      if (_storedImage == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please take a picture of the defect')),
        );
        return;
      }
      if (_selectedDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a due date')),
        );
        return;
      }
      final newDefect = Defect(
        buildingId: widget.buildingId,
        title: _titleController.text,
        description: _descController.text,
        photoPath: _storedImage!.path,
        deadline: _selectedDate!.toIso8601String(),
      );

      await DatabaseHelper.instance.createDefect(newDefect);

      if (mounted) Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add new Defect')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Container(
                width: double.infinity,
                height: 250,
                decoration: BoxDecoration(
                  border: Border.all(width: 1, color: Colors.grey),
                ),
                alignment: Alignment.center,
                child: _storedImage != null
                    ? Image.file(
                        _storedImage!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                      )
                    : const Text(
                        'No Image Taken',
                        style: TextStyle(color: Colors.grey),
                      ),
              ),
              const SizedBox(height: 10),

              ElevatedButton.icon(
                onPressed: _showImageSourceDialog,
                icon: const Icon(Icons.add_a_photo),
                label: const Text('Add Photo'),
              ),

              const SizedBox(height: 20),

              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Defect Title'),
                validator: (value) =>
                    value!.isEmpty ? 'This field must be filled!' : null,
              ),
              TextFormField(
                controller: _descController,
                decoration: const InputDecoration(
                  labelText: 'Defect Description',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 20),

              Row(
                children: [
                  Text(
                    _selectedDate == null
                        ? 'No Due Date Chosen!'
                        : 'Due Date: ${DateFormat('yyyy-MM-dd').format(_selectedDate!)}',
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _presentDatePicker,
                    child: const Text(
                      'Choose Date',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveDefect,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red[100],
                  ),
                  child: const Text(
                    'Save Defect',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
