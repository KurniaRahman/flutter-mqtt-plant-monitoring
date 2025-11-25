// lib/providers/database_provider.dart
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/sensor_data.dart';

class DatabaseProvider with ChangeNotifier {
  Database? _database;

  Future<Database> get database async { 
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async { 
    String path = join(await getDatabasesPath(), 'mqtt_app_database.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) {
        return db.execute(
          '''
          CREATE TABLE sensor_data(
            id INTEGER PRIMARY KEY AUTOINCREMENT, 
            timestamp INTEGER NOT NULL, 
            temperature REAL NOT NULL, 
            humidity REAL NOT NULL
          )
          ''',
        );
      },
    );
  }

  Future<void> insertSensorData(SensorData data) async { 
    final db = await database;
    await db.insert('sensor_data', data.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    notifyListeners();
  }

  Future<List<SensorData>> getHistoricalData() async { 
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('sensor_data', orderBy: 'timestamp DESC', limit: 100);
    return List.generate(maps.length, (i) { return SensorData.fromMap(maps[i]); });
  }
}