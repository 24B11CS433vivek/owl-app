import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/todo_model.dart';
import '../models/reminder_model.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('owl_assistant.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE todos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT,
        isDone INTEGER NOT NULL DEFAULT 0,
        createdAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE reminders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        message TEXT NOT NULL,
        scheduledTime TEXT NOT NULL,
        isRepeating INTEGER NOT NULL DEFAULT 0,
        repeatType TEXT NOT NULL DEFAULT 'none',
        animation TEXT NOT NULL DEFAULT 'assets/wave.json',
        sound TEXT NOT NULL DEFAULT 'birds',
        isActive INTEGER NOT NULL DEFAULT 1,
        hardBlock INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE screen_time (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        packageName TEXT NOT NULL,
        appName TEXT NOT NULL,
        limitMinutes INTEGER NOT NULL DEFAULT 60,
        isBlocked INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  // ── TODOS ──────────────────────────────────────────
  Future<int> insertTodo(TodoItem todo) async {
    final db = await database;
    return await db.insert('todos', todo.toMap());
  }

  Future<List<TodoItem>> getAllTodos() async {
    final db = await database;
    final maps = await db.query('todos', orderBy: 'createdAt DESC');
    return maps.map((m) => TodoItem.fromMap(m)).toList();
  }

  Future<int> updateTodo(TodoItem todo) async {
    final db = await database;
    return await db.update('todos', todo.toMap(), where: 'id = ?', whereArgs: [todo.id]);
  }

  Future<int> deleteTodo(int id) async {
    final db = await database;
    return await db.delete('todos', where: 'id = ?', whereArgs: [id]);
  }

  // ── REMINDERS ──────────────────────────────────────
  Future<int> insertReminder(Reminder reminder) async {
    final db = await database;
    return await db.insert('reminders', reminder.toMap());
  }

  Future<List<Reminder>> getAllReminders() async {
    final db = await database;
    final maps = await db.query('reminders', orderBy: 'scheduledTime ASC');
    return maps.map((m) => Reminder.fromMap(m)).toList();
  }

  Future<int> updateReminder(Reminder reminder) async {
    final db = await database;
    return await db.update('reminders', reminder.toMap(), where: 'id = ?', whereArgs: [reminder.id]);
  }

  Future<int> deleteReminder(int id) async {
    final db = await database;
    return await db.delete('reminders', where: 'id = ?', whereArgs: [id]);
  }

  // ── SCREEN TIME ────────────────────────────────────
  Future<int> insertScreenTimeRule(Map<String, dynamic> rule) async {
    final db = await database;
    return await db.insert('screen_time', rule);
  }

  Future<List<Map<String, dynamic>>> getAllScreenTimeRules() async {
    final db = await database;
    return await db.query('screen_time');
  }

  Future<int> updateScreenTimeRule(Map<String, dynamic> rule) async {
    final db = await database;
    return await db.update('screen_time', rule, where: 'id = ?', whereArgs: [rule['id']]);
  }

  Future<int> deleteScreenTimeRule(int id) async {
    final db = await database;
    return await db.delete('screen_time', where: 'id = ?', whereArgs: [id]);
  }

  Future close() async {
    final db = await database;
    db.close();
  }
}
