import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/mosque.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _db;

  Future<Database> get db async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'mosque_silence.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE mosques (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            latitude REAL NOT NULL,
            longitude REAL NOT NULL,
            radius_meters REAL NOT NULL DEFAULT 150.0,
            is_user_added INTEGER NOT NULL DEFAULT 0,
            osm_id TEXT
          )
        ''');
        // Track last osm sync date
        await db.execute('''
          CREATE TABLE metadata (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
      },
    );
  }

  // ── Mosques ──────────────────────────────────────────────────────────────

  Future<List<Mosque>> getAllMosques() async {
    final database = await db;
    final maps = await database.query('mosques');
    return maps.map(Mosque.fromMap).toList();
  }

  Future<List<Mosque>> getUserAddedMosques() async {
    final database = await db;
    final maps = await database.query(
      'mosques',
      where: 'is_user_added = ?',
      whereArgs: [1],
    );
    return maps.map(Mosque.fromMap).toList();
  }

  Future<int> insertMosque(Mosque mosque) async {
    final database = await db;
    return database.insert('mosques', mosque.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> insertMosques(List<Mosque> mosques) async {
    final database = await db;
    final batch = database.batch();
    for (final m in mosques) {
      batch.insert('mosques', m.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  Future<void> deleteMosque(int id) async {
    final database = await db;
    await database.delete('mosques', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateMosque(Mosque mosque) async {
    final database = await db;
    await database.update('mosques', mosque.toMap(),
        where: 'id = ?', whereArgs: [mosque.id]);
  }

  // ── Metadata ─────────────────────────────────────────────────────────────

  Future<String?> getMetadata(String key) async {
    final database = await db;
    final result = await database.query('metadata',
        where: 'key = ?', whereArgs: [key]);
    if (result.isEmpty) return null;
    return result.first['value'] as String?;
  }

  Future<void> setMetadata(String key, String value) async {
    final database = await db;
    await database.insert(
      'metadata',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
