import 'dart:io';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;
import 'package:task_compass/helpers/notification_helper.dart'; 
import 'package:task_compass/models/building.dart';
import 'package:task_compass/models/defect.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init() {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      ffi.sqfliteFfiInit();
      databaseFactory = ffi.databaseFactoryFfi;
    }
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('task_compass_final_v1.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final String dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const intType = 'INTEGER NOT NULL';

    await db.execute('''
      CREATE TABLE buildings (
        id $idType,
        name $textType,
        address $textType,
        type $textType,
        next_inspection_date $textType
      )
    ''');

    await db.execute('''
      CREATE TABLE defects(
        id $idType,
        building_id $intType,
        title $textType,
        description $textType,
        deadline $textType,
        is_fixed $intType,
        FOREIGN KEY (building_id) REFERENCES buildings (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE defect_photos (
        id $idType,
        defect_id $intType,
        photo_path $textType,
        FOREIGN KEY (defect_id) REFERENCES defects (id) ON DELETE CASCADE
      )
    ''');

    // 4. Notes
    await db.execute('''
      CREATE TABLE notes (
        id $idType,
        title $textType,
        content $textType,
        created_at $textType
      )
    ''');

    await db.execute('''
      CREATE TABLE inspection_history (
        id $idType,
        building_id $intType,
        inspection_date $textType,
        summary $textType,
        inspector_name $textType,
        created_at $textType,
        FOREIGN KEY (building_id) REFERENCES buildings (id) ON DELETE CASCADE
      )
    ''');
  }

  // --- CRUD Buildings ---
  Future<int> createBuilding(Building building) async {
    final db = await instance.database;
    return await db.insert('buildings', building.toMap());
  }

  Future<List<Building>> getAllBuildings() async {
    final db = await instance.database;
    final result = await db.query('buildings', orderBy: 'next_inspection_date ASC');
    return result.map((json) => Building.fromMap(json)).toList();
  }

  Future<int> updateBuilding(Building building) async {
    final db = await instance.database;
    final result = await db.update('buildings', building.toMap(), where: 'id = ?', whereArgs: [building.id]);
    
    await NotificationHelper.scheduleBuildingInspection(
      buildingId: building.id!,
      buildingName: building.name,
      inspectionDate: DateTime.parse(building.nextInspectionDate),
    );
    return result;
  }

  Future<int> deleteBuilding(int id) async {
    final db = await instance.database;
    await NotificationHelper.cancelBuildingNotifications(id);
    return await db.delete('buildings', where: 'id = ?', whereArgs: [id]);
  }

  
  Future<void> syncBuildingDateWithDefects(int buildingId) async {
    final db = await instance.database;
    // پیدا کردن زودترین ددلاین
    final result = await db.rawQuery('''
      SELECT MIN(deadline) as earliest_date
      FROM defects
      WHERE building_id = ? AND is_fixed = 0
    ''', [buildingId]);

    String? newDateStr = result.first['earliest_date'] as String?;

    if (newDateStr != null) {
      await db.update('buildings', {'next_inspection_date': newDateStr}, where: 'id = ?', whereArgs: [buildingId]);
      
      final buildingRes = await db.query('buildings', columns: ['name'], where: 'id = ?', whereArgs: [buildingId]);
      if (buildingRes.isNotEmpty) {
        await NotificationHelper.scheduleBuildingInspection(
          buildingId: buildingId,
          buildingName: buildingRes.first['name'] as String,
          inspectionDate: DateTime.parse(newDateStr),
        );
      }
    }
  }

  Future<void> createDefectWithPhotos(Defect defect) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      final defectId = await txn.insert('defects', defect.toMap());
      for (String photoPath in defect.photoPaths) {
        await txn.insert('defect_photos', {'defect_id': defectId, 'photo_path': photoPath});
      }
    });
    await syncBuildingDateWithDefects(defect.buildingId);
  }

  Future<void> updateDefectWithPhotos(Defect defect) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      await txn.update('defects', defect.toMap(), where: 'id = ?', whereArgs: [defect.id]);
      await txn.delete('defect_photos', where: 'defect_id = ?', whereArgs: [defect.id]);
      for (String path in defect.photoPaths) {
        await txn.insert('defect_photos', {'defect_id': defect.id, 'photo_path': path});
      }
    });
    await syncBuildingDateWithDefects(defect.buildingId);
  }

  Future<int> deleteDefect(int defectId) async {
    final db = await instance.database;
    final defectRes = await db.query('defects', columns: ['building_id'], where: 'id = ?', whereArgs: [defectId]);
    if (defectRes.isEmpty) return 0;
    
    final buildingId = defectRes.first['building_id'] as int;
    final result = await db.delete('defects', where: 'id = ?', whereArgs: [defectId]);
    
    await syncBuildingDateWithDefects(buildingId);
    return result;
  }

  Future<void> toggleDefectStatus(int defectId, int currentStatus) async {
    final db = await instance.database;
    final defectRes = await db.query('defects', columns: ['building_id'], where: 'id = ?', whereArgs: [defectId]);
    if (defectRes.isEmpty) return;
    
    final buildingId = defectRes.first['building_id'] as int;
    await db.update('defects', {'is_fixed': currentStatus == 0 ? 1 : 0}, where: 'id = ?', whereArgs: [defectId]);
    await syncBuildingDateWithDefects(buildingId);
  }

  Future<void> completeInspection(int buildingId, String inspectorName) async {
    final db = await instance.database;
    
    final buildingData = await db.query('buildings', where: 'id = ?', whereArgs: [buildingId]);
    if (buildingData.isEmpty) return;

    final currentBuilding = buildingData.first;
    final now = DateTime.now();

    // 2. ثبت در سوابق
    await db.insert('inspection_history', {
      'building_id': buildingId,
      'inspection_date': currentBuilding['next_inspection_date'],
      'summary': 'Inspection completed successfully.',
      'inspector_name': inspectorName,
      'created_at': now.toIso8601String(),
    });

    // 3. آپدیت تاریخ به ۵ سال بعد
    final nextDate = DateTime(now.year + 5, now.month, now.day, 9, 0);
    
    await db.update(
      'buildings',
      {'next_inspection_date': nextDate.toIso8601String()},
      where: 'id = ?',
      whereArgs: [buildingId],
    );

    // 4. تنظیم نوتیفیکیشن
    await NotificationHelper.scheduleBuildingInspection(
        buildingId: buildingId, 
        buildingName: currentBuilding['name'] as String, 
        inspectionDate: nextDate
    );
  }

  Future<List<Map<String, dynamic>>> getHistoryForBuilding(int buildingId) async {
    final db = await instance.database;
    return await db.query('inspection_history', where: 'building_id = ?', whereArgs: [buildingId], orderBy: 'created_at DESC');
  }

  // --- Helpers ---
  Future<List<Defect>> getDefectsForBuilding(int buildingId) async {
    final db = await instance.database;
    final defectMaps = await db.query('defects', where: 'building_id = ?', whereArgs: [buildingId], orderBy: 'deadline ASC');
    List<Defect> result = [];
    for (var map in defectMaps) {
      final defectId = map['id'] as int;
      final photoMaps = await db.query('defect_photos', where: 'defect_id = ?', whereArgs: [defectId]);
      final List<String> photoPaths = photoMaps.map((e) => e['photo_path'] as String).toList();
      result.add(Defect.fromMap(map, photos: photoPaths));
    }
    return result;
  }
  
  Future<List<Map<String, dynamic>>> getAllOpenDefectsWithBuildingName() async {
    final db = await instance.database;
    return await db.rawQuery('''
      SELECT d.*, b.name as building_name,
      (SELECT photo_path FROM defect_photos dp WHERE dp.defect_id = d.id LIMIT 1) as photo_path
      FROM defects d
      INNER JOIN buildings b ON d.building_id = b.id
      WHERE d.is_fixed = 0
      ORDER BY d.deadline ASC
    ''');
  }

  Future<int> createNote(Map<String, dynamic> note) async => await (await instance.database).insert('notes', note);
  Future<List<Map<String, dynamic>>> getAllNotes() async => await (await instance.database).query('notes', orderBy: 'created_at DESC');
  Future<int> deleteNote(int id) async => await (await instance.database).delete('notes', where: 'id = ?', whereArgs: [id]);
  Future<int> updateNote(int id, Map<String, dynamic> note) async => await (await instance.database).update('notes', note, where: 'id = ?', whereArgs: [id]);
}
