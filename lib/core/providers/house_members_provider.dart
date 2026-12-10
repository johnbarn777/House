import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_profile.dart';
import '../services/users_repository.dart';
import 'houses_provider.dart';

/// Profiles of everyone in the currently selected house.
final houseMembersProvider = FutureProvider<List<UserProfile>>((ref) async {
  final houseId = ref.watch(currentHouseIdProvider);
  if (houseId == null) return [];

  final houses = await ref.watch(housesProvider.future);
  final matches = houses.where((h) => h.id == houseId);
  if (matches.isEmpty) return [];

  return ref.read(usersRepositoryProvider).getUsers(matches.first.members);
});

/// Display name for each member id in the current house.
final memberNamesProvider = Provider<Map<String, String>>((ref) {
  final members = ref.watch(houseMembersProvider).asData?.value ?? [];
  return {
    for (final m in members)
      m.id: (m.displayName?.trim().isNotEmpty ?? false)
          ? m.displayName!.trim()
          : 'Housemate',
  };
});
