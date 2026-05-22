import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../data/habit_repository.dart';
import '../domain/habit.dart';
import 'today_habits_controller.dart';

class AddHabitModal extends ConsumerStatefulWidget {
  const AddHabitModal({super.key});

  @override
  ConsumerState<AddHabitModal> createState() => _AddHabitModalState();
}

class _AddHabitModalState extends ConsumerState<AddHabitModal> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  int _priority = 1;
  bool _isRecurring = true;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      final newHabit = Habit()
        ..title = _titleController.text.trim()
        ..priority = _priority
        ..isRecurring = _isRecurring;

      final repo = ref.read(habitRepositoryProvider);
      await repo.createHabit(newHabit);
      
      // Invalidate the provider so the Today screen reloads the list
      ref.invalidate(todayHabitsProvider);

      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Determine bottom padding for keyboard
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: 24 + bottomInset,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Create New Habit',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Habit Title',
                hintText: 'e.g., Read Quran for 15 mins',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a title';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text('Priority:'),
                const SizedBox(width: 16),
                ChoiceChip(
                  label: const Text('Low'),
                  selected: _priority == 0,
                  onSelected: (_) => setState(() => _priority = 0),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Med'),
                  selected: _priority == 1,
                  onSelected: (_) => setState(() => _priority = 1),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('High'),
                  selected: _priority == 2,
                  onSelected: (_) => setState(() => _priority = 2),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Daily Recurring'),
              subtitle: const Text('Turn off for one-time tasks'),
              value: _isRecurring,
              onChanged: (val) => setState(() => _isRecurring = val),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _submit,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 16.0),
                child: Text('Save Habit'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
