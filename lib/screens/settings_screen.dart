import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/expense_viewmodel.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _handleLoadSamples(BuildContext context) async {
    final vm = context.read<ExpenseViewModel>();
    final success = await vm.loadSampleExpenses();
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? '4 sample expenses added to SQLite.'
              : (vm.errorMessage ?? 'Could not add sample expenses.'),
        ),
      ),
    );
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final vm = context.read<ExpenseViewModel>();
    if (vm.expenses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('There are no expenses to clear.')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Clear All Expenses?'),
          content: Text(
            'This will permanently delete all ${vm.expenses.length} recorded '
                'expenses and their saved receipt photos. Your monthly budget limits '
                'will stay intact.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete All'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    final success = await vm.clearAllExpenses();
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'All expenses cleared.'
              : (vm.errorMessage ?? 'Could not clear expenses.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExpenseViewModel>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final textSizePercent = (vm.textScaleFactor * 100).round();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _SectionHeader(title: 'Display & Accessibility'),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                secondary: Icon(
                  vm.isDarkMode ? Icons.dark_mode : Icons.light_mode,
                ),
                title: const Text('Dark Mode'),
                subtitle: const Text('Reduce glare in low-light environments'),
                value: vm.isDarkMode,
                onChanged: vm.toggleDarkMode,
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.text_fields),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Text Size', style: textTheme.bodyLarge),
                              Text(
                                'Current scale: $textSizePercent%',
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (vm.textScaleFactor != 1.0)
                          TextButton(
                            onPressed: () => vm.setTextScaleFactor(1.0),
                            child: const Text('Reset'),
                          ),
                      ],
                    ),
                    Semantics(
                      label: 'Text size scale slider',
                      value: '$textSizePercent percent',
                      child: Slider(
                        value: vm.textScaleFactor,
                        min: 0.9,
                        max: 1.3,
                        divisions: 4,
                        label: '$textSizePercent%',
                        onChanged: vm.setTextScaleFactor,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Small', style: textTheme.labelSmall),
                          Text('Default', style: textTheme.labelSmall),
                          Text('Large', style: textTheme.labelSmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _SectionHeader(title: 'Budget Alerts'),
        Card(
          child: SwitchListTile(
            secondary: const Icon(Icons.warning_amber_rounded),
            title: const Text('Budget Threshold Warnings'),
            subtitle: const Text(
              'Highlight categories reaching 80% of their monthly cap',
            ),
            value: vm.showBudgetWarnings,
            onChanged: vm.toggleBudgetWarnings,
          ),
        ),
        const SizedBox(height: 20),
        _SectionHeader(title: 'Local Data Management'),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.storage_outlined),
                title: const Text('SQLite Database Status'),
                subtitle: Text(
                  '${vm.expenses.length} expense(s) and '
                      '${vm.budgets.length} budget categories stored on device',
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(
                  Icons.playlist_add,
                  color: colorScheme.primary,
                ),
                title: const Text('Load Sample Expenses'),
                subtitle: const Text('Insert 4 example entries for testing'),
                onTap: () => _handleLoadSamples(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(
                  Icons.delete_forever_outlined,
                  color: colorScheme.error,
                ),
                title: Text(
                  'Clear All Expenses',
                  style: TextStyle(color: colorScheme.error),
                ),
                subtitle: const Text(
                  'Permanently erase all expenses and receipt photos',
                ),
                onTap: () => _confirmClearAll(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _SectionHeader(title: 'About'),
        const Card(
          child: ListTile(
            leading: Icon(Icons.account_balance_wallet_outlined),
            title: Text('MyTusin — Personal Expense Tracker'),
            subtitle: Text(
              'Version 1.0.0 • Offline-first Flutter app with SQLite storage',
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
