import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../models/transaction_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  static const String tableTransactions = 'transactions';
  static const String _webStorageKey = 'fintrack_web_sqlite_transactions';

  bool get isWeb => kIsWeb;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('fintrack.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const realType = 'REAL NOT NULL';
    const textNullable = 'TEXT';

    await db.execute('''
      CREATE TABLE $tableTransactions (
        id $idType,
        title $textType,
        amount $realType,
        type $textType,
        category $textType,
        date $textType,
        notes $textNullable,
        receipt_path $textNullable
      )
    ''');
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE $tableTransactions ADD COLUMN receipt_path TEXT',
      );
    }
  }

  // ==========================================================
  // Web Fallback Persistence (Mendukung Chrome / Flutter Web)
  // ==========================================================
  Future<List<TransactionModel>> _getWebTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_webStorageKey);
    if (jsonString == null || jsonString.isEmpty) return [];

    try {
      final List<dynamic> decoded = jsonDecode(jsonString);
      return decoded
          .map((e) => TransactionModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveWebTransactions(List<TransactionModel> list) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(list.map((e) => e.toMap()).toList());
    await prefs.setString(_webStorageKey, encoded);
  }

  // ==========================================================
  // Operasi CRUD Asinkron (Multiplatform: Mobile SQLite & Web)
  // ==========================================================

  /// Menyimpan transaksi baru (Create)
  Future<int> insertTransaction(TransactionModel transaction) async {
    if (kIsWeb) {
      final list = await _getWebTransactions();
      int maxId = 0;
      for (final item in list) {
        if (item.id != null && item.id! > maxId) {
          maxId = item.id!;
        }
      }
      final newId = maxId + 1;
      final newTx = transaction.copyWith(id: newId);
      list.insert(0, newTx);
      await _saveWebTransactions(list);
      return newId;
    }

    final db = await database;
    return await db.insert(
      tableTransactions,
      transaction.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Mengambil semua transaksi dengan opsi filter (Read)
  Future<List<TransactionModel>> getAllTransactions({
    String? type,
    String? searchQuery,
    String? category,
  }) async {
    if (kIsWeb) {
      final list = await _getWebTransactions();
      final filtered = list.where((tx) {
        if (type != null && type.isNotEmpty && type != 'all') {
          if (tx.type != type) return false;
        }
        if (category != null && category.isNotEmpty && category != 'Semua') {
          if (tx.category != category) return false;
        }
        if (searchQuery != null && searchQuery.trim().isNotEmpty) {
          final query = searchQuery.trim().toLowerCase();
          if (!tx.title.toLowerCase().contains(query)) return false;
        }
        return true;
      }).toList();

      filtered.sort((a, b) => b.date.compareTo(a.date));
      return filtered;
    }

    final db = await database;

    String whereClause = '';
    final List<dynamic> whereArgs = [];

    if (type != null && type.isNotEmpty && type != 'all') {
      whereClause += 'type = ?';
      whereArgs.add(type);
    }

    if (category != null && category.isNotEmpty && category != 'Semua') {
      if (whereClause.isNotEmpty) whereClause += ' AND ';
      whereClause += 'category = ?';
      whereArgs.add(category);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      if (whereClause.isNotEmpty) whereClause += ' AND ';
      whereClause += 'title LIKE ?';
      whereArgs.add('%${searchQuery.trim()}%');
    }

    final result = await db.query(
      tableTransactions,
      where: whereClause.isNotEmpty ? whereClause : null,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'date DESC, id DESC',
    );

    return result.map((json) => TransactionModel.fromMap(json)).toList();
  }

  /// Mengambil satu transaksi berdasarkan ID (Read single)
  Future<TransactionModel?> getTransactionById(int id) async {
    if (kIsWeb) {
      final list = await _getWebTransactions();
      try {
        return list.firstWhere((e) => e.id == id);
      } catch (_) {
        return null;
      }
    }

    final db = await database;
    final maps = await db.query(
      tableTransactions,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return TransactionModel.fromMap(maps.first);
    }
    return null;
  }

  /// Memperbarui transaksi yang ada (Update)
  Future<int> updateTransaction(TransactionModel transaction) async {
    if (kIsWeb) {
      final list = await _getWebTransactions();
      final idx = list.indexWhere((e) => e.id == transaction.id);
      if (idx != -1) {
        list[idx] = transaction;
        await _saveWebTransactions(list);
        return 1;
      }
      return 0;
    }

    final db = await database;
    return await db.update(
      tableTransactions,
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  /// Menghapus transaksi berdasarkan ID (Delete)
  Future<int> deleteTransaction(int id) async {
    if (kIsWeb) {
      final list = await _getWebTransactions();
      final before = list.length;
      list.removeWhere((e) => e.id == id);
      await _saveWebTransactions(list);
      return before - list.length;
    }

    final db = await database;
    return await db.delete(
      tableTransactions,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Menghapus seluruh data transaksi (Reset)
  Future<int> deleteAllTransactions() async {
    if (kIsWeb) {
      final list = await _getWebTransactions();
      final count = list.length;
      await _saveWebTransactions([]);
      return count;
    }

    final db = await database;
    return await db.delete(tableTransactions);
  }

  /// Menghitung ringkasan total pemasukan, pengeluaran, dan saldo
  Future<Map<String, double>> getSummary() async {
    if (kIsWeb) {
      final list = await _getWebTransactions();
      double totalIncome = 0;
      double totalExpense = 0;
      for (final tx in list) {
        if (tx.isIncome) {
          totalIncome += tx.amount;
        } else if (tx.isExpense) {
          totalExpense += tx.amount;
        }
      }
      return {
        'income': totalIncome,
        'expense': totalExpense,
        'balance': totalIncome - totalExpense,
      };
    }

    final db = await database;

    final incomeResult = await db.rawQuery(
      'SELECT SUM(amount) as total FROM $tableTransactions WHERE type = ?',
      ['income'],
    );
    final expenseResult = await db.rawQuery(
      'SELECT SUM(amount) as total FROM $tableTransactions WHERE type = ?',
      ['expense'],
    );

    final totalIncome = (incomeResult.first['total'] as num?)?.toDouble() ?? 0.0;
    final totalExpense = (expenseResult.first['total'] as num?)?.toDouble() ?? 0.0;
    final balance = totalIncome - totalExpense;

    return {
      'income': totalIncome,
      'expense': totalExpense,
      'balance': balance,
    };
  }

  /// Mengambil pengeluaran dikelompokkan berdasarkan kategori
  Future<Map<String, double>> getCategoryExpenses() async {
    if (kIsWeb) {
      final list = await _getWebTransactions();
      final Map<String, double> categoryTotals = {};
      for (final tx in list) {
        if (tx.isExpense) {
          categoryTotals[tx.category] =
              (categoryTotals[tx.category] ?? 0.0) + tx.amount;
        }
      }
      return categoryTotals;
    }

    final db = await database;
    final result = await db.rawQuery('''
      SELECT category, SUM(amount) as total 
      FROM $tableTransactions 
      WHERE type = 'expense' 
      GROUP BY category 
      ORDER BY total DESC
    ''');

    final Map<String, double> categoryTotals = {};
    for (final row in result) {
      final category = row['category'] as String? ?? 'Lainnya';
      final total = (row['total'] as num?)?.toDouble() ?? 0.0;
      categoryTotals[category] = total;
    }
    return categoryTotals;
  }

  /// Menutup koneksi database
  Future<void> close() async {
    if (kIsWeb) return;
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
