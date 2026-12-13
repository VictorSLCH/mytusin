import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/expense.dart';
import '../viewmodels/expense_viewmodel.dart';
import '../widgets/budget_progress_bar.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/expense_card.dart';

class DashboardScreen extends StatelessWidget {
  final VoidCallback onViewAllTap;
  final ValueChanged<Expense> onExpenseTap;

  const DashboardScreen({
    super.key,
    required this.onViewAllTap,
    required this.onExpenseTap,
  });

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
    final monthLabel = DateFormat('MMMM yyyy').format(DateTime.now());

    if (vm.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final remaining = vm.remainingMonthlyBudget;
    final isOverBudget = remaining < 0;

    return RefreshIndicator(
      onRefresh: vm.loadInitialData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          // Monthly Overview Summary Card
          Card(
            color: colorScheme.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        monthLabel,
                        style: textTheme.labelLarge?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isOverBudget
                              ? colorScheme.errorContainer
                              : colorScheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isOverBudget
                              ? 'Over by ${currency.format(remaining.abs())}'
                              : '${currency.format(remaining)} left',
                          style: textTheme.labelMedium?.copyWith(
                            color: isOverBudget
                                ? colorScheme.onErrorContainer
                                : colorScheme.onSecondaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Total Spent This Month',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    currency.format(vm.totalMonthlySpent),
                    style: textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  BudgetProgressBar(
                    label: 'Overall Monthly Budget',
                    spent: vm.totalMonthlySpent,
                    limit: vm.totalMonthlyBudget,
                  ),
                ],
              ),
            ),
          ),

          // Conditional 80%+ Warning Banner
          if (vm.showBudgetWarnings && vm.warningBudgets.isNotEmpty) ...[
            const SizedBox(height: 14),
            Card(
              color: colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: colorScheme.onErrorContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Budget Alert (80%+ Used)',
                            style: textTheme.titleSmall?.copyWith(
                              color: colorScheme.onErrorContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Watch your spending in: '
                                '${vm.warningBudgets.map((b) => b.category).join(', ')}.',
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onErrorContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 22),

          // Recent Expenses Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Expenses',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (vm.expenses.isNotEmpty)
                TextButton(
                  onPressed: onViewAllTap,
                  child: const Text('View All'),
                ),
            ],
          ),
          const SizedBox(height: 8),

          if (vm.recentExpenses.isEmpty)
            const EmptyStateView(
              icon: Icons.account_balance_wallet_outlined,
              title: 'No expenses yet',
              subtitle:
              'Tap "Add Expense" below or load sample data in Settings to get started.',
            )
          else
            ...vm.recentExpenses.map(
                  (expense) => ExpenseCard(
                expense: expense,
                onTap: () => onExpenseTap(expense),
              ),
            ),
        ],
      ),
    );
  }
}
