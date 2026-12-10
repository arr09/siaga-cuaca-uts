import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

typedef DataMap = Map<String, dynamic>;

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('siagacuaca.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE weather_cache (
            id INTEGER PRIMARY KEY,
            city TEXT NOT NULL,
            temperature REAL NOT NULL,
            precipitation REAL NOT NULL,
            wind_speed REAL NOT NULL,
            risk_level TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE emergency_checklist (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            item_name TEXT NOT NULL,
            is_checked INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE local_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            note TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');

        final defaultItems = [
          'Dokumen Penting (KTP, KK, Ijazah) dalam Plastik Kedap Air',
          'Powerbank Terisi Penuh & Kabel Charger',
          'Obat-obatan Pribadi & Kotak P3K Mini',
          'Senter LED & Peluit Darurat',
          'Air Minum Kemasan & Makanan Tahan Lama (3 Hari)',
          'Pakaian Ganti & Jas Hujan',
        ];
        for (final item in defaultItems) {
          await db.insert('emergency_checklist', {
            'item_name': item,
            'is_checked': 0,
          });
        }
      },
    );
  }

  Future<void> saveWeatherCache(DataMap data) async {
    final db = await database;
    await db.insert(
      'weather_cache',
      {'id': 1, ...data},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<DataMap?> getWeatherCache() async {
    final db = await database;
    final maps = await db.query(
      'weather_cache',
      where: 'id = ?',
      whereArgs: [1],
    );
    return maps.isNotEmpty ? maps.first : null;
  }

  Future<List<DataMap>> getChecklist() async {
    final db = await database;
    return await db.query('emergency_checklist', orderBy: 'id ASC');
  }

  Future<void> toggleChecklist(int id, bool checked) async {
    final db = await database;
    await db.update(
      'emergency_checklist',
      {'is_checked': checked ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<DataMap>> getLogs() async {
    final db = await database;
    return await db.query('local_logs', orderBy: 'id DESC');
  }

  Future<void> addLog(String note) async {
    final db = await database;
    final timestamp = DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now());
    await db.insert('local_logs', {
      'note': note,
      'created_at': timestamp,
    });
  }

  Future<void> deleteLog(int id) async {
    final db = await database;
    await db.delete('local_logs', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> wipeAllUserData() async {
    final db = await database;
    await db.delete('local_logs');
    await db.update('emergency_checklist', {'is_checked': 0});
  }
}