import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/houses_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../widgets/account_card.dart';
import '../widgets/houses_card.dart';
import '../widgets/profile_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final housesAsyncValue = ref.watch(housesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Column(
        children: [
          Expanded(
            child: authState.when(
              data: (user) {
                if (user == null) {
                  return const Center(child: Text('Not signed in'));
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                  children: [
                    ProfileCard(
                      user: user,
                      onSignOut: () {
                        ref.read(authRepositoryProvider).signOut();
                      },
                    ),
                    housesAsyncValue.when(
                      data: (houses) =>
                          HousesCard(userId: user.uid, houses: houses),
                      loading: () => const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.textInk,
                        ),
                      ),
                      error: (error, stack) => Center(
                        child: Text(
                          "Couldn't load your houses.",
                          style: AppTextStyles.error,
                        ),
                      ),
                    ),
                    const AccountCard(),
                  ],
                );
              },
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.textInk),
              ),
              error: (error, stack) => Center(
                child: Text('Error: $error', style: AppTextStyles.error),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
