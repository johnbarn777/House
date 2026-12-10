import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_links.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/account_service.dart';
import '../../../core/services/auth_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/parchment_card.dart';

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
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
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
        backgroundColor: AppColors.backgroundParchment,
        title: Text('Delete account?', style: AppTextStyles.moduleTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This permanently deletes your account, profile, doubloons and '
              'items, and removes you from every ship. Chores and notes you '
              'created stay with the house. This cannot be undone.',
              style: AppTextStyles.body,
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
            child: Text('CANCEL', style: AppTextStyles.button),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'DELETE',
              style: AppTextStyles.button.copyWith(color: AppColors.error),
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

  @override
  Widget build(BuildContext context) {
    final isPasswordAccount =
        ref.watch(authRepositoryProvider).currentAuthMethod ==
        AuthMethod.password;

    return ParchmentCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(8),
      child: _busy
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.textInk),
              ),
            )
          : Column(
              children: [
                if (isPasswordAccount)
                  _tile(Icons.lock_reset, 'Reset password', _resetPassword),
                _tile(
                  Icons.privacy_tip_outlined,
                  'Privacy policy',
                  () => AppLinks.open(AppLinks.privacyPolicy),
                ),
                _tile(
                  Icons.help_outline,
                  'Help & support',
                  () => AppLinks.open(AppLinks.support),
                ),
                _tile(
                  Icons.delete_forever,
                  'Delete account',
                  _deleteAccount,
                  color: AppColors.error,
                ),
              ],
            ),
    );
  }

  Widget _tile(
    IconData icon,
    String label,
    VoidCallback onTap, {
    Color color = AppColors.textInk,
  }) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label, style: AppTextStyles.body.copyWith(color: color)),
      onTap: onTap,
    );
  }
}
