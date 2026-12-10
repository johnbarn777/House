import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/providers/user_provider.dart';
import '../../../core/theme/house_text.dart';
import '../../../core/theme/house_tokens.dart';
import '../../../core/widgets/grouped_list.dart';
import '../../../core/widgets/house_avatar.dart';
import '../../../core/widgets/house_sheet.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/undo_toast.dart';

/// Your photo, name and when you're usually free. Each field saves on its
/// own, so there is no separate edit mode.
class ProfileCard extends ConsumerStatefulWidget {
  const ProfileCard({super.key, required this.user});

  final User user;

  @override
  ConsumerState<ProfileCard> createState() => _ProfileCardState();
}

class _ProfileCardState extends ConsumerState<ProfileCard> {
  bool _uploading = false;

  DocumentReference<Map<String, dynamic>> get _doc =>
      ref.read(firestoreProvider).collection('users').doc(widget.user.uid);

  Future<void> _save(Map<String, Object?> fields, String done) async {
    try {
      await _doc.set(fields, SetOptions(merge: true));
      if (mounted) showUndoToast(context, done);
    } catch (_) {
      if (mounted) showUndoToast(context, "Couldn't save. Try again.");
    }
  }

  Future<void> _changePhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 80,
    );
    if (picked == null) return;
    setState(() => _uploading = true);
    try {
      final photoRef = FirebaseStorage.instance
          .ref()
          .child('profile_images')
          .child('${widget.user.uid}.jpg');
      await photoRef.putFile(
        File(picked.path),
        SettableMetadata(contentType: 'image/jpeg'),
      );
      final url = await photoRef.getDownloadURL();
      await _save({'photoURL': url}, 'Photo updated');
    } catch (_) {
      if (mounted) showUndoToast(context, "Couldn't upload that photo.");
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _editName(String current) async {
    final name = await showTextFieldSheet(
      context,
      title: 'Your name',
      initial: current,
      hint: 'What housemates call you',
    );
    if (name == null || name.isEmpty || name == current) return;
    await _save({'displayName': name}, 'Name saved');
  }

  Future<void> _editFreeTime(String current) async {
    final text = await showTextFieldSheet(
      context,
      title: "When you're free",
      initial: current,
      hint: 'Weeknights after 6, Saturday mornings',
      help: 'Helps housemates pick a fair time for chores.',
      maxLines: 3,
    );
    if (text == null || text == current) return;
    await _save({'scheduleDescription': text}, 'Saved');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final profile = ref.watch(currentUserProvider).value;
    final name = (profile?.displayName?.isNotEmpty ?? false)
        ? profile!.displayName!
        : (widget.user.displayName ?? '');
    final email = widget.user.email ?? profile?.email ?? '';
    final photo = profile?.photoURL ?? widget.user.photoURL;
    final free = profile?.scheduleDescription ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Semantics(
            button: true,
            label: 'Change photo',
            child: GestureDetector(
              onTap: _uploading ? null : _changePhoto,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  HouseAvatar(
                    id: widget.user.uid,
                    name: name.isEmpty ? '?' : name,
                    photoUrl: photo,
                    size: 88,
                  ),
                  if (_uploading)
                    const SizedBox(
                      width: 88,
                      height: 88,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: Space.m),
        Text(
          name.isEmpty ? 'Add your name' : name,
          textAlign: TextAlign.center,
          style: HouseText.title.copyWith(color: c.ink),
        ),
        if (email.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            email,
            textAlign: TextAlign.center,
            style: HouseText.subhead.copyWith(color: c.inkSecondary),
          ),
        ],
        Center(
          child: TextButton(
            onPressed: _uploading ? null : _changePhoto,
            style: TextButton.styleFrom(
              foregroundColor: c.accent,
              minimumSize: const Size(Sizes.minTouch, Sizes.minTouch),
            ),
            child: const Text('Change photo'),
          ),
        ),
        const SizedBox(height: Space.l),
        GroupedList(
          children: [
            ListRow(
              title: 'Name',
              trailing: Text(name.isEmpty ? 'Add' : name),
              showChevron: true,
              onTap: () => _editName(name),
            ),
            ListRow(
              title: "When you're free",
              subtitle: free.isEmpty ? 'Not set' : free,
              showChevron: true,
              onTap: () => _editFreeTime(free),
            ),
          ],
        ),
      ],
    );
  }
}

/// A sheet with one text field and a Save button. Returns the trimmed text,
/// or null if dismissed.
Future<String?> showTextFieldSheet(
  BuildContext context, {
  required String title,
  required String initial,
  String? hint,
  String? help,
  int maxLines = 1,
}) {
  final controller = TextEditingController(text: initial);
  return showHouseSheet<String>(
    context: context,
    title: title,
    builder: (sheet) {
      final c = sheet.colors;
      void save() => Navigator.pop(sheet, controller.text.trim());
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: controller,
            autofocus: true,
            maxLines: maxLines,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: maxLines == 1
                ? TextInputAction.done
                : TextInputAction.newline,
            onSubmitted: maxLines == 1 ? (_) => save() : null,
            style: HouseText.body.copyWith(color: c.ink),
            decoration: InputDecoration(
              hintText: hint,
              filled: true,
              fillColor: c.surfaceSecondary,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Radii.field),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          if (help != null) ...[
            const SizedBox(height: Space.s),
            Text(
              help,
              style: HouseText.footnote.copyWith(color: c.inkSecondary),
            ),
          ],
          const SizedBox(height: Space.xl),
          PillButton(label: 'Save', expand: true, onPressed: save),
        ],
      );
    },
  ).whenComplete(controller.dispose);
}
