import 'dart:io';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:task_compass/models/building.dart';
import 'package:task_compass/models/defect.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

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
    _database = await _initDB('task_compass.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final String dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    print('FULL DB FILE = $path');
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
        photo_path $textType,
        deadline $textType,
        is_fixed $intType,
        FOREIGN KEY (building_id) REFERENCES buildings (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
  }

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
    return await db.update(
      'buildings',
      building.toMap(),
      where: 'id = ?',
      whereArgs: [building.id],
    );
  }

  Future<int> deleteBuilding(int id) async {
    final db = await instance.database;
    return await db.delete('buildings', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> createDefect(Defect defect) async {
    final db = await instance.database;
    return await db.insert('defects', defect.toMap());
  }

  Future<List<Defect>> getDefectsByBuildingId(int buildingId) async {
    final db = await instance.database;
    final result = await db.query(
      'defects',
      where: 'building_id = ?',
      whereArgs: [buildingId],
      orderBy: 'deadline ASC',
    );
    return result.map((json) => Defect.fromMap(json)).toList();
  }

  Future<int> deleteDefect(int id) async {
    final db = await instance.database;
    return await db.delete('defects', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getAllOpenDefectsWithBuildingName() async {
    final db = await instance.database;
    return await db.rawQuery('''
      SELECT d.*, b.name as building_name 
      FROM defects d
      INNER JOIN buildings b ON d.building_id = b.id
      WHERE d.is_fixed = 0
      ORDER BY d.deadline ASC
    ''');
  }

  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  Future<int> createNote(Map<String, dynamic> note) async {
    final db = await instance.database;
    return await db.insert('notes', note);
  }

  Future<List<Map<String, dynamic>>> getAllNotes() async {
    final db = await instance.database;
    return await db.query('notes', orderBy: 'created_at DESC');
  }

  Future<int> deleteNote(int id) async {
    final db = await instance.database;
    return await db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> updateNote(int id, Map<String, dynamic> note) async {
    final db = await instance.database;
    return await db.update('notes', note, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> completeInspection(int buildingId) async {
    final db = await instance.database;
    final buildingData = await db.query(
      'buildings',
      where: 'id = ?',
      whereArgs: [buildingId],
    );
    if (buildingData.isEmpty) return;
    final now = DateTime.now();
    final nextDate = DateTime(now.year + 5, now.month, now.day);
    await db.update(
      'buildings',
      {'next_inspection_date': nextDate.toIso8601String()},
      where: 'id = ?',
      whereArgs: [buildingId],
    );
  }

  Future<void> toggleDefectStatus(int defectId, int currentStatus) async {
    final db = await instance.database;
    await db.update(
      'defects',
      {'is_fixed': currentStatus == 0 ? 1 : 0},
      where: 'id = ?',
      whereArgs: [defectId],
    );
  }

  Future<List<Defect>> getDefectsForBuilding(int buildingId) async {
    final db = await database;
    final maps = await db.query(
      'defects',
      where: 'building_id = ?',
      whereArgs: [buildingId],
    );
    return List.generate(maps.length, (i) {
      return Defect(
        id: maps[i]['id'] as int?,
        buildingId: maps[i]['building_id'] as int,
        title: maps[i]['title'] as String,
        description: maps[i]['description'] as String,
        photoPath: maps[i]['photo_path'] as String,
        isFixed: maps[i]['is_fixed'] as int,
        deadline: '${maps[i]['deadline']}',
      );
    });
  }
}
