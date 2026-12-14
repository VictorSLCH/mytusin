
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/expense.dart';
import '../services/image_service.dart';
import '../viewmodels/expense_viewmodel.dart';

class ExpenseFormScreen extends StatefulWidget {
  /// Pass an existing expense to open in Edit mode; leave null for Add mode.
  final Expense? existingExpense;

  const ExpenseFormScreen({
    super.key,
    this.existingExpense,
  });

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _imageService = ImageService();

  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _notesController;

  late String _selectedCategory;
  late DateTime _selectedDate;
  String? _receiptPath;

  // Tracks photos newly copied during this session so unsaved files get cleaned up.
  final List<String> _newlyPickedPaths = [];
  bool _isSaving = false;
  bool _isPickingImage = false;
  bool _didSave = false;

  bool get _isEditing => widget.existingExpense != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingExpense;
    final availableCategories = context.read<ExpenseViewModel>().categories;

    _titleController = TextEditingController(text: existing?.title ?? '');
    _amountController = TextEditingController(
      text: existing != null ? existing.amount.toStringAsFixed(2) : '',
    );
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _selectedCategory = existing?.category ??
        (availableCategories.isNotEmpty ? availableCategories.first : 'Food');
    _selectedDate = existing?.date ?? DateTime.now();
    _receiptPath = existing?.receiptPath;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _notesController.dispose();

    // Clean up any temporary receipt files created if the user cancelled without saving.
    if (!_didSave) {
      for (final path in _newlyPickedPaths) {
        _imageService.deleteReceiptFile(path);
      }
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = _selectedDate.isAfter(now) ? now : _selectedDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: now,
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _pickReceipt(ImageSource source) async {
    if (_isPickingImage) return;
    setState(() {
      _isPickingImage = true;
    });

    final result = await _imageService.pickAndSaveReceipt(source);

    if (!mounted) return;
    setState(() {
      _isPickingImage = false;
    });

    if (result.wasCancelled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No receipt photo selected.')),
      );
      return;
    }

    if (result.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage!),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    if (result.filePath != null) {
      _newlyPickedPaths.add(result.filePath!);
      setState(() {
        _receiptPath = result.filePath;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Receipt photo attached.')),
      );
    }
  }

  void _removeReceipt() {
    setState(() {
      _receiptPath = null;
    });
  }

  Future<void> _saveExpense() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    setState(() {
      _isSaving = true;
    });

    final vm = context.read<ExpenseViewModel>();
    final cleanedNotes = _notesController.text.trim();
    final parsedAmount = double.parse(_amountController.text.trim());

    final expenseData = Expense(
      id: widget.existingExpense?.id,
      title: _titleController.text.trim(),
      amount: parsedAmount,
      category: _selectedCategory,
      date: _selectedDate,
      notes: cleanedNotes.isEmpty ? null : cleanedNotes,
      receiptPath: _receiptPath,
    );

    final bool success;
    if (_isEditing) {
      success = await vm.updateExpense(
        expenseData,
        previousReceiptPath: widget.existingExpense?.receiptPath,
      );
    } else {
      success = await vm.addExpense(expenseData);
    }

    if (!mounted) return;

    if (success) {
      _didSave = true;
      // Delete any intermediate receipts picked earlier in this same form session.
      for (final path in _newlyPickedPaths) {
        if (path != _receiptPath) {
          await _imageService.deleteReceiptFile(path);
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Expense updated successfully.'
                : 'Expense saved to SQLite.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(vm.errorMessage ?? 'Could not save expense.'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExpenseViewModel>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    // Ensure the selected category is always present in the dropdown items.
    final categoryItems = [...vm.categories];
    if (!categoryItems.contains(_selectedCategory)) {
      categoryItems.add(_selectedCategory);
    }

    final formattedDate = DateFormat('dd MMM yyyy').format(_selectedDate);
    final receiptFile =
    _receiptPath != null && _receiptPath!.isNotEmpty ? File(_receiptPath!) : null;
    final hasValidReceiptFile = receiptFile != null && receiptFile.existsSync();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Expense' : 'Add Expense'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Title Field
                TextFormField(
                  controller: _titleController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: 80,
                  decoration: const InputDecoration(
                    labelText: 'Expense Title *',
                    hintText: 'e.g. Chicken Rice Lunch',
                    prefixIcon: Icon(Icons.edit_note),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) {
                      return 'Please enter an expense title.';
                    }
                    if (text.length < 2) {
                      return 'Title must be at least 2 characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                // Amount Field
                TextFormField(
                  controller: _amountController,
                  keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Amount *',
                    prefixText: 'RM ',
                    hintText: '0.00',
                    prefixIcon: Icon(Icons.payments_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) {
                      return 'Please enter an amount.';
                    }
                    final amount = double.tryParse(text);
                    if (amount == null) {
                      return 'Enter a valid numeric amount.';
                    }
                    if (amount <= 0) {
                      return 'Amount must be greater than RM 0.';
                    }
                    if (amount > 1000000) {
                      return 'Amount cannot exceed RM 1,000,000.';
                    }
                    if (!RegExp(r'^\d*(\.\d{1,2})?$').hasMatch(text)) {
                      return 'Use at most 2 decimal places (e.g. 12.50).';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Category Dropdown
                DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Category *',
                    prefixIcon: Icon(Icons.category_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: categoryItems
                      .map(
                        (cat) => DropdownMenuItem<String>(
                      value: cat,
                      child: Text(cat),
                    ),
                  )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedCategory = value;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),

                // Date Picker Row
                InkWell(
                  borderRadius: BorderRadius.circular(4),
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Expense Date *',
                      prefixIcon: Icon(Icons.calendar_today_outlined),
                      border: OutlineInputBorder(),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(formattedDate, style: textTheme.bodyLarge),
                        Text(
                          'Change',
                          style: textTheme.labelLarge?.copyWith(
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Optional Notes Field
                TextFormField(
                  controller: _notesController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 3,
                  maxLength: 250,
                  decoration: const InputDecoration(
                    labelText: 'Notes (Optional)',
                    hintText: 'Merchant name, payment method, or details...',
                    alignLabelWithHint: true,
                    prefixIcon: Padding(
                      padding: EdgeInsets.only(bottom: 40),
                      child: Icon(Icons.notes_outlined),
                    ),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                // Receipt Photo Section (Task 4 Mobile Capability)
                Text(
                  'Receipt Photo (Optional)',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (hasValidReceiptFile) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              receiptFile,
                              height: 200,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: _removeReceipt,
                              icon: Icon(
                                Icons.delete_outline,
                                color: colorScheme.error,
                              ),
                              label: Text(
                                'Remove Photo',
                                style: TextStyle(color: colorScheme.error),
                              ),
                            ),
                          ),
                        ] else if (_receiptPath != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.broken_image_outlined,
                                  color: colorScheme.onErrorContainer,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Previously saved receipt file could not be found.',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onErrorContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                        ] else ...[
                          Text(
                            'Snap a receipt photo with your camera or choose one from your gallery.',
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _isPickingImage
                                    ? null
                                    : () => _pickReceipt(ImageSource.camera),
                                icon: const Icon(Icons.camera_alt_outlined),
                                label: const Text('Camera'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _isPickingImage
                                    ? null
                                    : () => _pickReceipt(ImageSource.gallery),
                                icon: const Icon(Icons.photo_library_outlined),
                                label: const Text('Gallery'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Save Button
                FilledButton.icon(
                  onPressed: _isSaving ? null : _saveExpense,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: _isSaving
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Icon(Icons.check),
                  label: Text(
                    _isEditing ? 'Update Expense' : 'Save Expense',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}