import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/theme/house_text.dart';
import '../../../core/theme/house_tokens.dart';
import '../../../core/widgets/pill_button.dart';

class ChoreCompletionDialog extends ConsumerStatefulWidget {
  final String choreId;

  const ChoreCompletionDialog({super.key, required this.choreId});

  @override
  ConsumerState<ChoreCompletionDialog> createState() =>
      _ChoreCompletionDialogState();
}

class _ChoreCompletionDialogState extends ConsumerState<ChoreCompletionDialog> {
  final _noteController = TextEditingController();
  File? _selectedImage;
  bool _isUploading = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 70,
    );

    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  Future<void> _submit() async {
    setState(() {
      _isUploading = true;
    });

    try {
      String? photoUrl;
      if (_selectedImage != null) {
        photoUrl = await ref
            .read(storageServiceProvider)
            .uploadFile(_selectedImage!, 'chore_completions/${widget.choreId}');
      }

      if (mounted) {
        Navigator.of(context).pop({
          'note': _noteController.text.trim().isEmpty
              ? null
              : _noteController.text.trim(),
          'photoUrl': photoUrl,
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Couldn't upload the photo. Try again."),
          ),
        );
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Dialog(
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.group),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Add a photo or note',
              style: HouseText.title2.copyWith(color: c.ink),
            ),
            const SizedBox(height: Space.l),
            if (_selectedImage != null)
              Stack(
                alignment: Alignment.topRight,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(Radii.field),
                    child: Image.file(
                      _selectedImage!,
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove photo',
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => setState(() => _selectedImage = null),
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: PillButton(
                      label: 'Camera',
                      icon: Icons.photo_camera_outlined,
                      style: PillStyle.tinted,
                      onPressed: () => _pickImage(ImageSource.camera),
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  Expanded(
                    child: PillButton(
                      label: 'Photos',
                      icon: Icons.photo_library_outlined,
                      style: PillStyle.tinted,
                      onPressed: () => _pickImage(ImageSource.gallery),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: Space.m),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                hintText: 'Add a note (optional)',
              ),
              style: HouseText.body.copyWith(color: c.ink),
              maxLines: 3,
            ),
            const SizedBox(height: Space.xl),
            Row(
              children: [
                Expanded(
                  child: PillButton(
                    label: 'Cancel',
                    style: PillStyle.plain,
                    onPressed: _isUploading
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: Space.s),
                Expanded(
                  child: PillButton(
                    label: 'Done',
                    busy: _isUploading,
                    onPressed: _submit,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
