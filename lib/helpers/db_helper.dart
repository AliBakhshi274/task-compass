import 'dart:io';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:task_compass/models/building.dart';
import 'package:task_compass/models/defect.dart';
// For desktop support
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

class DatabaseHelper {
  // Singleton pattern for one instance
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init() {
    // Initialize FFI for desktop platforms
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      ffi.sqfliteFfiInit();
      databaseFactory = ffi.databaseFactoryFfi;
    }
  }

  // Get the database instance if it exists, otherwise initialize it
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('task_compass.db');
    return _database!;
  }

  // Initialize the database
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
      photo_path $textType,
      deadline $textType,
      is_fixed $intType,
      FOREIGN KEY (building_id) REFERENCES buildings (id) ON DELETE CASCADE
      )
    ''');
  }

  // Building methods
  Future<int> createBuilding(Building building) async {
    final db = await instance.database;
    return await db.insert('buildings', building.toMap());
  }

  Future<List<Building>> getAllBuildings() async {
    final db = await instance.database;
    final result = await db.query(
      'buildings',
      orderBy: 'next_inspection_date ASC',
    );
    return result.map((json) => Building.fromMap(json)).toList();
  }

  // Defect methods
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

  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
