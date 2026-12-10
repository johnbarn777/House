import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/house_members_provider.dart';
import '../../../core/providers/houses_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../models/chore.dart';
import '../providers/chores_provider.dart';

class AddEditChoreScreen extends ConsumerStatefulWidget {
  final Chore? chore;

  const AddEditChoreScreen({super.key, this.chore});

  @override
  ConsumerState<AddEditChoreScreen> createState() => _AddEditChoreScreenState();
}

class _AddEditChoreScreenState extends ConsumerState<AddEditChoreScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  DateTime? _selectedDate;
  RepeatSchedule _repeatSchedule = RepeatSchedule.none;
  late Set<String> _assignees;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.chore?.title ?? '');
    _descriptionController = TextEditingController(
      text: widget.chore?.description ?? '',
    );
    _selectedDate = widget.chore?.dueDate;
    _repeatSchedule = widget.chore?.repeatSchedule ?? RepeatSchedule.none;
    final existing = widget.chore?.assignedToIds;
    final me = ref.read(authStateProvider).value?.uid;
    _assignees = existing != null ? existing.toSet() : {if (me != null) me};
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _saveChore() async {
    if (!_formKey.currentState!.validate()) return;

    final houseId = ref.read(currentHouseIdProvider);
    if (houseId == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error: No house selected')),
        );
      }
      return;
    }

    // Validation: One-time chores must have a due date
    if (_repeatSchedule == RepeatSchedule.none && _selectedDate == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a due date or repeat schedule'),
          ),
        );
      }
      return;
    }

    // Default to Today for repeating chores if no date selected
    DateTime? finalDueDate = _selectedDate;
    if (_repeatSchedule != RepeatSchedule.none && finalDueDate == null) {
      finalDueDate = DateTime.now();
    }

    final newChore = Chore(
      id: widget.chore?.id ?? '', // ID is ignored on add, used on update
      houseId: houseId,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      dueDate: finalDueDate,
      repeatSchedule: _repeatSchedule,
      assignedToIds: _assignees.toList(),
      isCompleted: widget.chore?.isCompleted ?? false,
      completedBy: widget.chore?.completedBy,
      completedAt: widget.chore?.completedAt,
      photoUrl: widget.chore?.photoUrl,
      completionNote: widget.chore?.completionNote,
      snoozeHistory: widget.chore?.snoozeHistory ?? const [],
    );

    setState(() => _isSaving = true);
    final controller = ref.read(choreControllerProvider.notifier);
    if (widget.chore == null) {
      await controller.addChore(newChore);
    } else {
      await controller.updateChore(newChore);
    }
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (ref.read(choreControllerProvider).hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Couldn't save the chore. Try again.")),
      );
      return;
    }
    Navigator.of(context).pop();
  }

  Widget _buildAssigneePicker() {
    final membersAsync = ref.watch(houseMembersProvider);
    return membersAsync.when(
      data: (members) {
        if (members.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Assigned crew',
              style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.textInk,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: members.map((member) {
                final selected = _assignees.contains(member.id);
                return FilterChip(
                  label: Text(
                    (member.displayName?.isNotEmpty ?? false)
                        ? member.displayName!
                        : 'Pirate',
                  ),
                  selected: selected,
                  onSelected: (value) => setState(() {
                    value
                        ? _assignees.add(member.id)
                        : _assignees.remove(member.id);
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 4),
            Text(
              _assignees.isEmpty
                  ? 'Nobody assigned: open for any crew member to grab.'
                  : 'Assigned crew get reminders on their phones.',
              style: GoogleFonts.nunito(
                fontSize: 12,
                color: AppColors.textParchment,
              ),
            ),
          ],
        );
      },
      loading: () => const LinearProgressIndicator(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.chore == null ? 'Add Chore' : 'Edit Chore'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                style: const TextStyle(color: AppColors.textInk),
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'What needs to be done?',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                style: const TextStyle(color: AppColors.textInk),
                decoration: const InputDecoration(
                  labelText: 'Description (Optional)',
                  hintText: 'Add details...',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),

              // Date Picker
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate ?? DateTime.now(),
                    firstDate: DateTime.now().subtract(
                      const Duration(days: 365),
                    ),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    builder: (context, child) {
                      return Theme(
                        data: ThemeData.dark().copyWith(
                          colorScheme: const ColorScheme.dark(
                            primary: AppColors.primarySea,
                            onPrimary: Colors.white,
                            surface: AppColors.surfaceWood,
                            onSurface: Colors.white,
                          ),
                        ),
                        child: child!,
                      );
                    },
                  );
                  if (picked != null) {
                    setState(() => _selectedDate = picked);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundParchment,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        color: AppColors.textParchment,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _selectedDate == null
                            ? 'Select Due Date (Optional)'
                            : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                        style: GoogleFonts.montserrat(
                          fontSize: 16,
                          color: _selectedDate == null
                              ? AppColors.textParchment
                              : AppColors.textInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Repeat Schedule Dropdown
              DropdownButtonFormField<RepeatSchedule>(
                initialValue: _repeatSchedule,
                dropdownColor: AppColors.surfaceWood,
                decoration: const InputDecoration(
                  labelText: 'Repeat',
                  prefixIcon: Icon(
                    Icons.repeat,
                    color: AppColors.textParchment,
                  ),
                ),
                items: RepeatSchedule.values.map((schedule) {
                  return DropdownMenuItem(
                    value: schedule,
                    child: Text(
                      schedule.name.toUpperCase(),
                      style: const TextStyle(color: AppColors.textInk),
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _repeatSchedule = value);
                },
              ),

              const SizedBox(height: 16),
              _buildAssigneePicker(),

              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _isSaving ? null : _saveChore,
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        widget.chore == null ? 'Create Chore' : 'Save Changes',
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
