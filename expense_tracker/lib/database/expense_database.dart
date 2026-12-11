import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/expense.dart';

class ExpenseDatabase {
  static final ExpenseDatabase instance = ExpenseDatabase._init();

  static Database? _database;

  ExpenseDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('expenses_v4.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    // Increment version to force upgrade/recreate
    return await openDatabase(
      path,
      version: 5,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const realType = 'REAL NOT NULL';
    const intType = 'INTEGER NOT NULL';

    await db.execute('''
CREATE TABLE expenses ( 
  id $idType, 
  category $textType,
  amount $realType,
  date $textType,
  color $intType,
  month $intType,
  year $intType,
  is_income INTEGER NOT NULL DEFAULT 0,
  currency TEXT NOT NULL DEFAULT 'TRY',
  original_amount REAL,
  receipt TEXT
  )
''');
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE expenses ADD COLUMN color INTEGER DEFAULT 0xFF000000',
      );
    }
    if (oldVersion < 3) {
      await db.execute(
        'ALTER TABLE expenses ADD COLUMN month INTEGER DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE expenses ADD COLUMN year INTEGER DEFAULT 0',
      );
    }
    if (oldVersion < 4) {
      await db.execute(
        'ALTER TABLE expenses ADD COLUMN is_income INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (oldVersion < 5) {
      await db.execute(
        "ALTER TABLE expenses ADD COLUMN currency TEXT NOT NULL DEFAULT 'TRY'",
      );
      await db.execute('ALTER TABLE expenses ADD COLUMN original_amount REAL');
      await db.execute('ALTER TABLE expenses ADD COLUMN receipt TEXT');
    }
  }

  Future<Expense> create(Expense expense) async {
    final db = await instance.database;

    final id = await db.insert('expenses', expense.toMap());
    return Expense.fromMap({...expense.toMap(), 'id': id});
  }

  Future<Expense> readExpense(int id) async {
    final db = await instance.database;

    final maps = await db.query('expenses', where: 'id = ?', whereArgs: [id]);

    if (maps.isNotEmpty) {
      return Expense.fromMap(maps.first);
    } else {
      throw Exception('ID $id not found');
    }
  }

  Future<List<Expense>> readAllExpenses() async {
    final db = await instance.database;

    final orderBy = 'date DESC';
    final result = await db.query('expenses', orderBy: orderBy);

    return result.map((json) => Expense.fromMap(json)).toList();
  }

  Future<int> update(Expense expense) async {
    final db = await instance.database;

    return db.update(
      'expenses',
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  /// Deletes every entry and inserts [expenses] in one transaction.
  Future<void> replaceAll(List<Expense> expenses) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      await txn.delete('expenses');
      final batch = txn.batch();
      for (final e in expenses) {
        batch.insert('expenses', e.toMap()..remove('id'));
      }
      await batch.commit(noResult: true);
    });
  }

  Future<int> delete(int id) async {
    final db = await instance.database;

    return await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}
