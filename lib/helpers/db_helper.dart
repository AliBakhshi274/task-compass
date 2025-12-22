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

    // New Table: Notes
    await db.execute('''
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        created_at TEXT NOT NULL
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

  Future<List<Map<String, dynamic>>> getAllOpenDefectsWithBuildingName() async {
    final db = await instance.database;

    // RAW SQL Query to join 'defects' and 'buildings' tables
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

  // --- Note Methods ---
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
}
