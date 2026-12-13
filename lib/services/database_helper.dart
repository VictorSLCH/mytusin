import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/budget.dart';
import '../models/expense.dart';

class DatabaseHelper {
  // Singleton pattern: ensures the whole app shares one database connection.
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'mytusin.db');

    return await openDatabase(
      fullPath,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        category TEXT NOT NULL,
        date TEXT NOT NULL,
        notes TEXT,
        receipt_path TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category TEXT NOT NULL UNIQUE,
        monthly_limit REAL NOT NULL
      )
    ''');

    // Pre-seed starter monthly budget caps so the app works immediately on launch.
    final defaultBudgets = [
      {'category': 'Food', 'monthly_limit': 600.0},
      {'category': 'Transport', 'monthly_limit': 250.0},
      {'category': 'Utilities', 'monthly_limit': 200.0},
      {'category': 'Shopping', 'monthly_limit': 300.0},
      {'category': 'Other', 'monthly_limit': 200.0},
    ];

    for (final item in defaultBudgets) {
      await db.insert('budgets', item);
    }
  }

  // -------------------- EXPENSE CRUD --------------------

  Future<int> insertExpense(Expense expense) async {
    final db = await database;
    return await db.insert(
      'expenses',
      expense.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Expense>> getAllExpenses() async {
    final db = await database;
    final rows = await db.query(
      'expenses',
      orderBy: 'date DESC, id DESC',
    );
    return rows.map((row) => Expense.fromMap(row)).toList();
  }

  Future<int> updateExpense(Expense expense) async {
    final db = await database;
    return await db.update(
      'expenses',
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  Future<int> deleteExpense(int id) async {
    final db = await database;
    return await db.delete(
      'expenses',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearAllExpenses() async {
    final db = await database;
    await db.delete('expenses');
  }

  // -------------------- BUDGET OPERATIONS --------------------

  Future<List<Budget>> getAllBudgets() async {
    final db = await database;
    final rows = await db.query('budgets', orderBy: 'id ASC');
    return rows.map((row) => Budget.fromMap(row)).toList();
  }

  Future<int> updateBudgetLimit(String category, double newLimit) async {
    final db = await database;
    return await db.update(
      'budgets',
      {'monthly_limit': newLimit},
      where: 'category = ?',
      whereArgs: [category],
    );
  }
}
