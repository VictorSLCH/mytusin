import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/expense.dart';
import '../viewmodels/expense_viewmodel.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/expense_card.dart';

class HistoryScreen extends StatefulWidget {
  final ValueChanged<Expense> onExpenseTap;

  const HistoryScreen({
    super.key,
    required this.onExpenseTap,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    final initialQuery = context.read<ExpenseViewModel>().searchQuery;
    _searchController = TextEditingController(text: initialQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearAllFilters() {
    _searchController.clear();
    context.read<ExpenseViewModel>().clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExpenseViewModel>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final currency = NumberFormat.currency(
      locale: 'en_MY',
      symbol: 'RM ',
      decimalDigits: 2,
    );

    if (vm.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final filterOptions = ['All', ...vm.categories];
    final filtered = vm.filteredExpenses;
    final filteredTotal = filtered.fold<double>(
      0.0,
          (sum, item) => sum + item.amount,
    );
    final hasActiveFilters =
        vm.searchQuery.trim().isNotEmpty || vm.selectedCategory != 'All';

    return Column(
      children: [
        // Search Input
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: vm.setSearchQuery,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search by title, category, or note...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: vm.searchQuery.isNotEmpty
                  ? IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _searchController.clear();
                  vm.setSearchQuery('');
                },
              )
                  : null,
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),

        // Category Filter Chips
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: filterOptions.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = filterOptions[index];
              final isSelected = vm.selectedCategory == category;
              return ChoiceChip(
                label: Text(category),
                selected: isSelected,
                onSelected: (_) => vm.setSelectedCategory(category),
              );
            },
          ),
        ),

        // Results Summary Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${filtered.length} ${filtered.length == 1 ? 'expense' : 'expenses'}'
                      ' • ${currency.format(filteredTotal)}',
                  style: textTheme.labelLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (hasActiveFilters)
                TextButton(
                  onPressed: _clearAllFilters,
                  child: const Text('Reset'),
                ),
            ],
          ),
        ),

        // Filtered Expense List or Empty State
        Expanded(
          child: vm.expenses.isEmpty
              ? const EmptyStateView(
            icon: Icons.receipt_long_outlined,
            title: 'No expenses recorded yet',
            subtitle:
            'Tap "Add Expense" below or load sample data in Settings to populate your history.',
          )
              : filtered.isEmpty
              ? EmptyStateView(
            icon: Icons.search_off_outlined,
            title: 'No matching expenses',
            subtitle:
            'Try a different keyword or switch back to All categories.',
            actionLabel: 'Clear Filters',
            onActionPressed: _clearAllFilters,
          )
              : RefreshIndicator(
            onRefresh: vm.loadInitialData,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final expense = filtered[index];
                return ExpenseCard(
                  expense: expense,
                  onTap: () => widget.onExpenseTap(expense),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}