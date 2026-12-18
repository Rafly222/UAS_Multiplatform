import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/transaction_model.dart';
import '../services/preference_service.dart';

class TransactionProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final PreferenceService _prefService = PreferenceService.instance;

  List<TransactionModel> _transactions = [];
  bool _isLoading = false;
  String _errorMessage = '';

  // Ringkasan Keuangan
  double _totalIncome = 0.0;
  double _totalExpense = 0.0;
  double _balance = 0.0;
  Map<String, double> _categoryExpenses = {};

  // Pengaturan Preferensi Pengguna
  String _userName = 'Mahasiswa Informatika';
  double _monthlyBudget = 3000000.0;
  bool _hideBalance = false;

  // Filter & Search
  String _selectedType = 'all'; // 'all', 'income', 'expense'
  String _selectedCategory = 'Semua';
  String _searchQuery = '';

  // Getters
  List<TransactionModel> get transactions => _transactions;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;

  double get totalIncome => _totalIncome;
  double get totalExpense => _totalExpense;
  double get balance => _balance;
  Map<String, double> get categoryExpenses => _categoryExpenses;

  String get userName => _userName;
  double get monthlyBudget => _monthlyBudget;
  bool get hideBalance => _hideBalance;

  String get selectedType => _selectedType;
  String get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;

  // Persentase pemakaian anggaran
  double get budgetUsageRatio {
    if (_monthlyBudget <= 0) return 0.0;
    final ratio = _totalExpense / _monthlyBudget;
    return ratio > 1.0 ? 1.0 : (ratio < 0.0 ? 0.0 : ratio);
  }

  TransactionProvider() {
    initApp();
  }

  /// Inisialisasi awal aplikasi: memuat preferensi & data SQLite
  Future<void> initApp() async {
    _isLoading = true;
    notifyListeners();

    try {
      // 1. Baca data dari Shared Preferences
      _userName = await _prefService.getUserName();
      _monthlyBudget = await _prefService.getMonthlyBudget();
      _hideBalance = await _prefService.getHideBalance();

      // 2. Muat data transaksi
      await _fetchTransactionsInternal();

      // 3. Cek apakah ini pertama kali aplikasi dijalankan
      final isFirst = await _prefService.isFirstRun();
      if (isFirst) {
        await _seedInitialData();
        await _fetchTransactionsInternal();
      }

      await _fetchSummaryInternal();
      _errorMessage = '';
    } catch (e) {
      _errorMessage = 'Gagal memuat data awal: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Seed data awal agar aplikasi langsung memiliki data contoh yang realistis
  Future<void> _seedInitialData() async {
    final now = DateTime.now();
    final sampleData = [
      TransactionModel(
        title: 'Kiriman Bulanan Orang Tua',
        amount: 2500000,
        type: 'income',
        category: 'Gaji / Kiriman',
        date: now.subtract(const Duration(days: 4)),
        notes: 'Transfer via BCA',
      ),
      TransactionModel(
        title: 'Gaji Asisten Praktikum',
        amount: 750000,
        type: 'income',
        category: 'Gaji / Kiriman',
        date: now.subtract(const Duration(days: 3)),
        notes: 'Praktikum Pemrograman Multiplatform',
      ),
      TransactionModel(
        title: 'Beli Buku Pemrograman Flutter',
        amount: 150000,
        type: 'expense',
        category: 'Pendidikan',
        date: now.subtract(const Duration(days: 2)),
        notes: 'Gramedia Tokopedia',
      ),
      TransactionModel(
        title: 'Makan Siang Bersama Teman',
        amount: 45000,
        type: 'expense',
        category: 'Makanan & Minuman',
        date: now.subtract(const Duration(days: 1)),
        notes: 'Kantin Kampus',
      ),
      TransactionModel(
        title: 'Bensin Motor',
        amount: 35000,
        type: 'expense',
        category: 'Transportasi',
        date: now,
        notes: 'Pertalite SPBU',
      ),
    ];

    for (final item in sampleData) {
      await _dbHelper.insertTransaction(item);
    }
  }

  /// Memuat data transaksi sesuai kriteria pencarian dan filter
  Future<void> loadTransactions() async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      await _fetchTransactionsInternal();
      await _fetchSummaryInternal();
    } catch (e) {
      _errorMessage = 'Terjadi kesalahan saat membaca database: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _fetchTransactionsInternal() async {
    _transactions = await _dbHelper.getAllTransactions(
      type: _selectedType,
      category: _selectedCategory,
      searchQuery: _searchQuery,
    );
  }

  Future<void> _fetchSummaryInternal() async {
    final summary = await _dbHelper.getSummary();
    _totalIncome = summary['income'] ?? 0.0;
    _totalExpense = summary['expense'] ?? 0.0;
    _balance = summary['balance'] ?? 0.0;

    _categoryExpenses = await _dbHelper.getCategoryExpenses();
  }

  /// Menambah transaksi baru ke SQLite (Asynchronous Insert)
  Future<bool> addTransaction(TransactionModel transaction) async {
    try {
      await _dbHelper.insertTransaction(transaction);
      await _fetchTransactionsInternal();
      await _fetchSummaryInternal();
      _errorMessage = '';
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menyimpan transaksi: $e';
      notifyListeners();
      return false;
    }
  }

  /// Memperbarui transaksi yang ada di SQLite (Asynchronous Update)
  Future<bool> updateTransaction(TransactionModel transaction) async {
    try {
      await _dbHelper.updateTransaction(transaction);
      await _fetchTransactionsInternal();
      await _fetchSummaryInternal();
      _errorMessage = '';
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal memperbarui transaksi: $e';
      notifyListeners();
      return false;
    }
  }

  /// Menghapus transaksi dari SQLite (Asynchronous Delete)
  Future<bool> deleteTransaction(int id) async {
    try {
      await _dbHelper.deleteTransaction(id);
      await _fetchTransactionsInternal();
      await _fetchSummaryInternal();
      _errorMessage = '';
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menghapus transaksi: $e';
      notifyListeners();
      return false;
    }
  }

  /// Mengosongkan semua data SQLite
  Future<bool> resetAllData() async {
    try {
      await _dbHelper.deleteAllTransactions();
      await _fetchTransactionsInternal();
      await _fetchSummaryInternal();
      _errorMessage = '';
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal mereset database: $e';
      notifyListeners();
      return false;
    }
  }

  // --- Filter & Search Controls ---
  void setFilterType(String type) {
    if (_selectedType != type) {
      _selectedType = type;
      loadTransactions();
    }
  }

  void setFilterCategory(String category) {
    if (_selectedCategory != category) {
      _selectedCategory = category;
      loadTransactions();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    loadTransactions();
  }

  // --- User Profile & Preferences Controls ---
  Future<void> updateUserProfile(String name, double budget) async {
    _userName = name;
    _monthlyBudget = budget;
    notifyListeners();

    await _prefService.setUserName(name);
    await _prefService.setMonthlyBudget(budget);
  }

  Future<void> toggleHideBalance() async {
    _hideBalance = !_hideBalance;
    notifyListeners();
    await _prefService.setHideBalance(_hideBalance);
  }
}
