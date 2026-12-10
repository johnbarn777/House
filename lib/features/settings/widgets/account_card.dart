import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_links.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/account_service.dart';
import '../../../core/services/auth_repository.dart';
import '../../../core/theme/house_tokens.dart';
import '../../../core/widgets/grouped_list.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/undo_toast.dart';

/// Account actions: password reset, legal links and account deletion
/// (App Store guideline 5.1.1(v) requires in-app deletion).
class AccountCard extends ConsumerStatefulWidget {
  const AccountCard({super.key});

  @override
  ConsumerState<AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends ConsumerState<AccountCard> {
  bool _busy = false;

  void _toast(String message) {
    if (mounted) showUndoToast(context, message);
  }

  Future<void> _resetPassword() async {
    final email = ref.read(authRepositoryProvider).currentUser?.email;
    if (email == null) return;
    try {
      await ref.read(authRepositoryProvider).sendPasswordResetEmail(email);
      _toast('Password reset email sent to $email');
    } catch (e) {
      _toast(friendlyAuthError(e));
    }
  }

  Future<void> _deleteAccount() async {
    final auth = ref.read(authRepositoryProvider);
    final needsPassword = auth.currentAuthMethod == AuthMethod.password;
    final passwordController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete account?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This permanently deletes your account, profile, points and '
              'items, and removes you from every house. Chores and notes you '
              'created stay with the house. This cannot be undone.',
            ),
            if (needsPassword) ...[
              const SizedBox(height: 16),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm your password',
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Delete',
              style: TextStyle(color: Theme.of(ctx).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    final password = passwordController.text;
    passwordController.dispose();
    if (confirmed != true) return;

    if (needsPassword && password.isEmpty) {
      _toast('Enter your password to delete your account.');
      return;
    }

    setState(() => _busy = true);
    try {
      final deleted = await ref
          .read(accountServiceProvider)
          .deleteAccount(password: needsPassword ? password : null);
      if (!deleted) _toast('Account deletion cancelled.');
    } catch (e) {
      _toast(friendlyAuthError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(authRepositoryProvider).signOut();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isPasswordAccount =
        ref.watch(authRepositoryProvider).currentAuthMethod ==
        AuthMethod.password;
    Icon icon(IconData data) => Icon(data, color: c.accent);

    if (_busy) {
      return const Padding(
        padding: EdgeInsets.all(Space.xxl),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Account'),
        GroupedList(
          dividerIndent: Space.l + 24 + Space.m,
          children: [
            if (isPasswordAccount)
              ListRow(
                leading: icon(Icons.lock_reset_rounded),
                title: 'Reset password',
                onTap: _resetPassword,
              ),
            ListRow(
              leading: icon(Icons.privacy_tip_outlined),
              title: 'Privacy policy',
              showChevron: true,
              onTap: () => AppLinks.open(AppLinks.privacyPolicy),
            ),
            ListRow(
              leading: icon(Icons.help_outline_rounded),
              title: 'Help & support',
              showChevron: true,
              onTap: () => AppLinks.open(AppLinks.support),
            ),
          ],
        ),
        const SizedBox(height: Space.section),
        GroupedList(
          children: [
            ListRow(title: 'Sign out', destructive: true, onTap: _signOut),
            ListRow(
              title: 'Delete account',
              destructive: true,
              onTap: _deleteAccount,
            ),
          ],
        ),
      ],
    );
  }
}
