import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/budget.dart';
import '../viewmodels/expense_viewmodel.dart';
import '../widgets/budget_progress_bar.dart';
import '../widgets/expense_card.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  Future<void> _openEditBudgetDialog(
      BuildContext context,
      Budget budget,
      ) async {
    final newLimit = await showDialog<double>(
      context: context,
      builder: (_) => _EditBudgetDialog(budget: budget),
    );

    if (newLimit == null || !context.mounted) return;

    final vm = context.read<ExpenseViewModel>();
    final success = await vm.updateBudgetLimit(budget.category, newLimit);
    if (!context.mounted) return;

    final currency = NumberFormat.currency(
      locale: 'en_MY',
      symbol: 'RM ',
      decimalDigits: 2,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? '${budget.category} budget updated to ${currency.format(newLimit)}.'
              : (vm.errorMessage ?? 'Could not update budget limit.'),
        ),
      ),
    );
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
    final monthLabel = DateFormat('MMMM yyyy').format(DateTime.now());

    if (vm.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: vm.loadInitialData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Overall Monthly Budget Card
          Card(
            color: colorScheme.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$monthLabel Budget Plan',
                    style: textTheme.labelLarge?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    currency.format(vm.totalMonthlyBudget),
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Total monthly cap across ${vm.budgets.length} categories',
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  BudgetProgressBar(
                    label: 'Combined Monthly Usage',
                    spent: vm.totalMonthlySpent,
                    limit: vm.totalMonthlyBudget,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Category Limits',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap Edit on any category to adjust its monthly cap.',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),

          // Individual Category Budget Cards
          ...vm.budgets.map((budget) {
            final spent = vm.spentForCategoryThisMonth(budget.category);
            final remaining = budget.monthlyLimit - spent;
            final isOver = remaining < 0;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: colorScheme.primaryContainer,
                          foregroundColor: colorScheme.onPrimaryContainer,
                          child: Icon(
                            ExpenseCard.iconForCategory(budget.category),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                budget.category,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                isOver
                                    ? 'Exceeded by ${currency.format(remaining.abs())}'
                                    : '${currency.format(remaining)} remaining',
                                style: textTheme.bodySmall?.copyWith(
                                  color: isOver
                                      ? colorScheme.error
                                      : colorScheme.onSurfaceVariant,
                                  fontWeight: isOver
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () =>
                              _openEditBudgetDialog(context, budget),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Edit'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    BudgetProgressBar(
                      label: 'Monthly Progress',
                      spent: spent,
                      limit: budget.monthlyLimit,
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _EditBudgetDialog extends StatefulWidget {
  final Budget budget;

  const _EditBudgetDialog({required this.budget});

  @override
  State<_EditBudgetDialog> createState() => _EditBudgetDialogState();
}

class _EditBudgetDialogState extends State<_EditBudgetDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _limitController;

  @override
  void initState() {
    super.initState();
    _limitController = TextEditingController(
      text: widget.budget.monthlyLimit.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _limitController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final parsed = double.parse(_limitController.text.trim());
    Navigator.of(context).pop(parsed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Edit ${widget.budget.category} Budget'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _limitController,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Monthly Limit',
            prefixText: 'RM ',
            hintText: 'e.g. 500.00',
            border: OutlineInputBorder(),
          ),
          validator: (value) {
            final text = value?.trim() ?? '';
            if (text.isEmpty) {
              return 'Please enter a budget amount.';
            }
            final amount = double.tryParse(text);
            if (amount == null) {
              return 'Enter a valid number.';
            }
            if (amount <= 0) {
              return 'Budget limit must be greater than RM 0.';
            }
            if (amount > 1000000) {
              return 'Limit cannot exceed RM 1,000,000.';
            }
            return null;
          },
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Save'),
        ),
      ],
    );
  }
}