import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/houses_provider.dart';
import '../../../core/theme/house_text.dart';
import '../../../core/theme/house_tokens.dart';
import '../widgets/account_card.dart';
import '../widgets/houses_card.dart';
import '../widgets/profile_card.dart';

/// Profile, houses and account, as one grouped page pushed from House.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final user = ref.watch(authStateProvider).value;
    final housesAsync = ref.watch(housesProvider);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(title: const Text('Profile and account')),
      body: user == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.fromLTRB(
                Space.screen,
                Space.s,
                Space.screen,
                Space.section + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                ProfileCard(user: user),
                const SizedBox(height: Space.section),
                housesAsync.when(
                  data: (houses) =>
                      HousesCard(userId: user.uid, houses: houses),
                  loading: () => const Padding(
                    padding: EdgeInsets.all(Space.xl),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, _) => Text(
                    "Couldn't load your houses.",
                    style: HouseText.subhead.copyWith(color: c.danger),
                  ),
                ),
                const SizedBox(height: Space.section),
                const AccountCard(),
              ],
            ),
    );
  }
}
