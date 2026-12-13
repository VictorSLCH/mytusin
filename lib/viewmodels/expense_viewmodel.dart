import 'package:flutter/foundation.dart';

import '../models/budget.dart';
import '../models/expense.dart';
import '../services/database_helper.dart';
import '../services/image_service.dart';

class ExpenseViewModel extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;
  final ImageService _imageService = ImageService();

  List<Expense> _expenses = [];
  List<Budget> _budgets = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Filter state for Transaction History
  String _searchQuery = '';
  String _selectedCategory = 'All';

  // Accessibility & UI preferences (controlled from Settings)
  bool _isDarkMode = false;
  double _textScaleFactor = 1.0;
  bool _showBudgetWarnings = true;

  // -------------------- GETTERS --------------------

  List<Expense> get expenses => List.unmodifiable(_expenses);
  List<Budget> get budgets => List.unmodifiable(_budgets);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;

  bool get isDarkMode => _isDarkMode;
  double get textScaleFactor => _textScaleFactor;
  bool get showBudgetWarnings => _showBudgetWarnings;

  List<String> get categories {
    if (_budgets.isEmpty) {
      return const ['Food', 'Transport', 'Utilities', 'Shopping', 'Other'];
    }
    return _budgets.map((b) => b.category).toList();
  }

  /// Expenses recorded in the current calendar month.
  List<Expense> get currentMonthExpenses {
    final now = DateTime.now();
    return _expenses
        .where((e) => e.date.year == now.year && e.date.month == now.month)
        .toList();
  }

  double get totalMonthlySpent {
    return currentMonthExpenses.fold(0.0, (sum, item) => sum + item.amount);
  }

  double get totalMonthlyBudget {
    return _budgets.fold(0.0, (sum, item) => sum + item.monthlyLimit);
  }

  double get remainingMonthlyBudget {
    return totalMonthlyBudget - totalMonthlySpent;
  }

  double get monthlyBudgetRatio {
    if (totalMonthlyBudget <= 0) return 0.0;
    return totalMonthlySpent / totalMonthlyBudget;
  }

  double spentForCategoryThisMonth(String category) {
    return currentMonthExpenses
        .where((e) => e.category == category)
        .fold(0.0, (sum, item) => sum + item.amount);
  }

  /// Categories that have reached 80% or more of their monthly cap.
  List<Budget> get warningBudgets {
    return _budgets.where((b) {
      if (b.monthlyLimit <= 0) return false;
      final spent = spentForCategoryThisMonth(b.category);
      return (spent / b.monthlyLimit) >= 0.8;
    }).toList();
  }

  /// Up to 5 most recent expenses for the Dashboard preview.
  List<Expense> get recentExpenses {
    return _expenses.take(5).toList();
  }

  /// Expenses filtered by category chip and search keyword for History.
  List<Expense> get filteredExpenses {
    final query = _searchQuery.trim().toLowerCase();
    return _expenses.where((expense) {
      final matchesCategory =
          _selectedCategory == 'All' || expense.category == _selectedCategory;
      final matchesQuery = query.isEmpty ||
          expense.title.toLowerCase().contains(query) ||
          expense.category.toLowerCase().contains(query) ||
          (expense.notes?.toLowerCase().contains(query) ?? false);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  // -------------------- DATABASE ACTIONS --------------------

  Future<void> loadInitialData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _db.getAllExpenses(),
        _db.getAllBudgets(),
      ]);
      _expenses = results[0] as List<Expense>;
      _budgets = results[1] as List<Budget>;
    } catch (e) {
      _errorMessage = 'Failed to load saved data: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addExpense(Expense expense) async {
    try {
      await _db.insertExpense(expense);
      _expenses = await _db.getAllExpenses();
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Could not save expense: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateExpense(
      Expense updatedExpense, {
        String? previousReceiptPath,
      }) async {
    try {
      await _db.updateExpense(updatedExpense);

      // Remove old local image file if the user replaced or removed the receipt.
      if (previousReceiptPath != null &&
          previousReceiptPath != updatedExpense.receiptPath) {
        await _imageService.deleteReceiptFile(previousReceiptPath);
      }

      _expenses = await _db.getAllExpenses();
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Could not update expense: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteExpense(Expense expense) async {
    if (expense.id == null) return false;
    try {
      await _db.deleteExpense(expense.id!);
      await _imageService.deleteReceiptFile(expense.receiptPath);
      _expenses = await _db.getAllExpenses();
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Could not delete expense: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateBudgetLimit(String category, double newLimit) async {
    try {
      await _db.updateBudgetLimit(category, newLimit);
      _budgets = await _db.getAllBudgets();
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Could not update budget limit: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> clearAllExpenses() async {
    try {
      for (final item in _expenses) {
        await _imageService.deleteReceiptFile(item.receiptPath);
      }
      await _db.clearAllExpenses();
      _expenses = [];
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Could not reset expenses: $e';
      notifyListeners();
      return false;
    }
  }

  /// Inserts sample entries for quick demo/testing from the Settings screen.
  Future<bool> loadSampleExpenses() async {
    final now = DateTime.now();
    final samples = [
      Expense(
        title: 'Chicken Rice Lunch',
        amount: 12.50,
        category: 'Food',
        date: now,
        notes: 'Paid via QR',
      ),
      Expense(
        title: 'RON95 Fuel Top-Up',
        amount: 55.00,
        category: 'Transport',
        date: now.subtract(const Duration(days: 1)),
        notes: 'Full tank',
      ),
      Expense(
        title: 'Mobile Data Plan',
        amount: 48.00,
        category: 'Utilities',
        date: now.subtract(const Duration(days: 2)),
      ),
      Expense(
        title: 'USB-C Charging Cable',
        amount: 39.90,
        category: 'Shopping',
        date: now.subtract(const Duration(days: 3)),
      ),
    ];

    try {
      for (final sample in samples) {
        await _db.insertExpense(sample);
      }
      _expenses = await _db.getAllExpenses();
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Could not add sample expenses: $e';
      notifyListeners();
      return false;
    }
  }

  // -------------------- FILTER & ACCESSIBILITY SETTERS --------------------

  void setSearchQuery(String value) {
    _searchQuery = value;
    notifyListeners();
  }

  void setSelectedCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategory = 'All';
    notifyListeners();
  }

  void toggleDarkMode(bool value) {
    _isDarkMode = value;
    notifyListeners();
  }

  void setTextScaleFactor(double scale) {
    _textScaleFactor = scale.clamp(0.9, 1.3);
    notifyListeners();
  }

  void toggleBudgetWarnings(bool value) {
    _showBudgetWarnings = value;
    notifyListeners();
  }
}
