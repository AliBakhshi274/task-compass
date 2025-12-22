import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';


class BackupHelper {
  static Future<void> exportBackup(BuildContext context) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final dbFolder = await getDatabasesPath();
      final dbPath = path.join(dbFolder, 'task_compass.db');
      final imagesDirPath = '${appDir.path}/defect_images';

      final zipPath = '${appDir.path}/TaskCompass_Backup.zip';
      final encoder = ZipFileEncoder();
      encoder.create(zipPath);

      final dbFile = File(dbPath);
      if (await dbFile.exists()) {
        encoder.addFile(dbFile, 'task_compass.db');
      }

      final imagesDir = Directory(imagesDirPath);
      if (await imagesDir.exists()) {
        encoder.addDirectory(imagesDir, includeDirName: true);
      }

      encoder.close();

      final xFile = XFile(zipPath);
      await Share.shareXFiles([xFile], text: 'TaskCompass Backup File');

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup created and ready to share!')),
      );
    } catch (e) {
      print("Export Error: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error creating backup: $e')));
    }
  }

  static Future<void> importBackup(BuildContext context) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip'],
      );

      if (result == null) return;

      final pickedFile = File(result.files.single.path!);
      final appDir = await getApplicationDocumentsDirectory();
      final zipFilePath = '${appDir.path}/import_backup.zip';
      final zipFile = await pickedFile.copy(zipFilePath);

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );

      final dbFolder = await getDatabasesPath();
      final dbPath = path.join(dbFolder, 'task_compass.db');

      // Ensure old database is closed and deleted
      if (await File(dbPath).exists()) {
        try {
          await File(dbPath).delete();
        } catch (_) {}
      }

      final inputStream = InputFileStream(zipFile.path);
      final archive = ZipDecoder().decodeBuffer(inputStream);

      for (var file in archive.files) {
        if (file.isFile) {
          if (file.name == 'task_compass.db') {
            File(dbPath).writeAsBytesSync(file.content as List<int>);
          } else if (file.name.startsWith('defect_images/')) {
            final filename = path.basename(file.name);
            final imagesDir = Directory('${appDir.path}/defect_images');
            if (!await imagesDir.exists()) {
              await imagesDir.create(recursive: true);
            }
            File('${imagesDir.path}/$filename')
              ..createSync(recursive: true)
              ..writeAsBytesSync(file.content as List<int>);
          }
        }
      }

      Navigator.of(context).pop();

      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Import Successful'),
          content: const Text(
            'Backup restored successfully. Close the app completely and reopen it.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      Navigator.of(context).pop();
      print("Import Error: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error restoring backup: $e')));
    }
  }

  static Future<void> createAndShareBackup(BuildContext context) async {
    await exportBackup(context);
  }
}
