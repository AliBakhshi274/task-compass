import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as path;
import 'package:task_compass/helpers/notification_helper.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _companyNameController = TextEditingController();
  final _inspectorNameController = TextEditingController();
  File? _logoImage;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    NotificationHelper.init();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _companyNameController.text = prefs.getString('company_name') ?? '';
      _inspectorNameController.text = prefs.getString('inspector_name') ?? '';

      final logoPath = prefs.getString('logo_path');
      if (logoPath != null && File(logoPath).existsSync()) {
        _logoImage = File(logoPath);
      }
      _isLoading = false;
    });
  }

  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);

    if (image == null) return;

    final appDir = await getApplicationDocumentsDirectory();
    final fileName = 'company_logo.png';
    final savedImage = await File(image.path).copy('${appDir.path}/$fileName');

    setState(() {
      _logoImage = savedImage;
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('company_name', _companyNameController.text);
    await prefs.setString('inspector_name', _inspectorNameController.text);

    if (_logoImage != null) {
      await prefs.setString('logo_path', _logoImage!.path);
    }

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Settings saved')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Report Settings')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  "Report Header Information (PDF)",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),

                Center(
                  child: GestureDetector(
                    onTap: _pickLogo,
                    child: CircleAvatar(
                      radius: 60,
                      backgroundColor: Colors.grey[200],
                      backgroundImage: _logoImage != null
                          ? FileImage(_logoImage!)
                          : null,
                      child: _logoImage == null
                          ? const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_a_photo,
                                  size: 30,
                                  color: Colors.grey,
                                ),
                                Text(
                                  "Add Logo",
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                TextField(
                  controller: _companyNameController,
                  decoration: const InputDecoration(
                    labelText: 'Company Name',
                    border: OutlineInputBorder(),
                    helperText:
                        'This name will be printed at the top of all reports',
                  ),
                ),
                const SizedBox(height: 20),


                TextField(
                  controller: _inspectorNameController,
                  decoration: const InputDecoration(
                    labelText: 'Name of Inspector',
                    border: OutlineInputBorder(),
                    helperText:
                        'Name of the inspector to be printed on reports',
                  ),
                ),
                const SizedBox(height: 40),

                ElevatedButton.icon(
                  onPressed: _saveSettings,
                  icon: const Icon(Icons.save),
                  label: const Text('Save Settings'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    backgroundColor: Colors.blue.shade800,
                    foregroundColor: Colors.white,
                  ),
                ),


                const SizedBox(height: 20),

                ElevatedButton.icon(
                  onPressed: () async {
                    await NotificationHelper.testNotification();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Test notification scheduled in 5 seconds'),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.notifications_active),
                  label: const Text('Teset Notification'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                ),
              ],
            ),
    );
  }
}
