import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/providers/houses_provider.dart';
import '../../../core/theme/house_text.dart';
import '../../../core/theme/house_tokens.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/undo_toast.dart';
import '../fridge_labels.dart';
import '../models/fridge_item.dart';
import '../providers/fridge_provider.dart';

class AddEditFridgeItemScreen extends ConsumerStatefulWidget {
  final FridgeItem? item;

  const AddEditFridgeItemScreen({super.key, this.item});

  @override
  ConsumerState<AddEditFridgeItemScreen> createState() =>
      _AddEditFridgeItemScreenState();
}

class _AddEditFridgeItemScreenState
    extends ConsumerState<AddEditFridgeItemScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _quantityController;
  late TextEditingController _unitController;
  late FridgeCategory _selectedCategory;
  late StorageLocation _selectedLocation;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item?.name ?? '');
    _quantityController = TextEditingController(
      text: widget.item?.quantity.toString() ?? '1',
    );
    _unitController = TextEditingController(text: widget.item?.unit ?? '');
    _selectedCategory = widget.item?.category ?? FridgeCategory.other;
    _selectedLocation = widget.item?.location ?? StorageLocation.fridge;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  Future<void> _saveItem() async {
    if (!_formKey.currentState!.validate()) return;

    final houseId = ref.read(currentHouseIdProvider);
    if (houseId == null) return;

    final name = _nameController.text.trim();
    final quantity = double.tryParse(_quantityController.text.trim()) ?? 1.0;
    setState(() => _saving = true);
    final unit = _unitController.text.trim();

    try {
      if (widget.item == null) {
        // Add new item
        final newItem = FridgeItem(
          // Firestore's add() assigns the id.
          id: '',
          name: name,
          category: _selectedCategory,
          quantity: quantity,
          unit: unit,
          houseId: houseId,
          location: _selectedLocation,
          status: StockStatus.inStock,
        );
        await ref
            .read(fridgeRepositoryProvider)
            .addFridgeItem(houseId, newItem);
      } else {
        // Update existing item
        final updatedItem = widget.item!.copyWith(
          name: name,
          category: _selectedCategory,
          quantity: quantity,
          unit: unit,
          location: _selectedLocation,
        );
        await ref
            .read(fridgeRepositoryProvider)
            .updateFridgeItem(houseId, updatedItem);
      }

      if (mounted) context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showUndoToast(context, "Couldn't save the item. Try again.");
    }
  }

  InputDecoration _field(BuildContext context, String hint) {
    final c = context.colors;
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: c.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.field),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget _label(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.xs, 0, Space.xs, Space.s),
    child: Text(
      text.toUpperCase(),
      style: HouseText.eyebrow.copyWith(color: context.colors.inkSecondary),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isNew = widget.item == null;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(title: Text(isNew ? 'New item' : 'Edit item')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            Space.screen,
            Space.s,
            Space.screen,
            Space.section + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            _label(context, 'Name'),
            TextFormField(
              controller: _nameController,
              autofocus: isNew,
              textCapitalization: TextCapitalization.sentences,
              style: HouseText.body.copyWith(color: c.ink),
              decoration: _field(context, 'Milk, rice, dish soap'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Give it a name'
                  : null,
            ),
            const SizedBox(height: Space.xl),
            _label(context, 'How much'),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _quantityController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: HouseText.body.copyWith(color: c.ink),
                    decoration: _field(context, '1'),
                    validator: (value) =>
                        double.tryParse(value?.trim() ?? '') == null
                        ? 'Enter a number'
                        : null,
                  ),
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: TextFormField(
                    controller: _unitController,
                    style: HouseText.body.copyWith(color: c.ink),
                    decoration: _field(context, 'pcs, L, kg'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.xl),
            _label(context, 'Where it lives'),
            SegmentedButton<StorageLocation>(
              showSelectedIcon: false,
              segments: [
                for (final l in StorageLocation.values)
                  ButtonSegment(value: l, label: Text(locationLabel(l))),
              ],
              selected: {_selectedLocation},
              onSelectionChanged: (v) =>
                  setState(() => _selectedLocation = v.first),
            ),
            const SizedBox(height: Space.xl),
            _label(context, 'Kind'),
            Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              children: [
                for (final cat in FridgeCategory.values)
                  ChoiceChip(
                    label: Text(categoryLabel(cat)),
                    selected: _selectedCategory == cat,
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  ),
              ],
            ),
            const SizedBox(height: Space.section),
            PillButton(
              label: isNew ? 'Add item' : 'Save',
              expand: true,
              busy: _saving,
              onPressed: _saveItem,
            ),
          ],
        ),
      ),
    );
  }
}
