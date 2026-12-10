import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/house_members_provider.dart';
import '../../../core/theme/app_text_styles.dart';

class LeaderboardCard extends ConsumerWidget {
  const LeaderboardCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(houseMembersProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'WANTED POSTERS',
              style: AppTextStyles.moduleTitle.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 10),
            membersAsync.when(
              data: (users) {
                // Sort by points (descending)
                final sortedUsers = users.toList()
                  ..sort(
                    (a, b) => b.lifetimePoints.compareTo(a.lifetimePoints),
                  );

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: sortedUsers.length,
                  itemBuilder: (context, index) {
                    final user = sortedUsers[index];
                    final isFirst = index == 0;
                    final isLast =
                        index == sortedUsers.length - 1 &&
                        sortedUsers.length > 1;

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundImage: user.photoURL != null
                            ? NetworkImage(user.photoURL!)
                            : null,
                        child: user.photoURL == null
                            ? Text(
                                (user.displayName?.isNotEmpty ?? false)
                                    ? user.displayName![0].toUpperCase()
                                    : '?',
                              )
                            : null,
                      ),
                      title: Text(user.displayName ?? 'Unknown Pirate'),
                      subtitle: Text("${user.lifetimePoints} XP"),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isFirst)
                            const Text("👑", style: TextStyle(fontSize: 24)),
                          if (isLast)
                            const Text(
                              "🍕",
                              style: TextStyle(fontSize: 24),
                            ), // Pizza penalty!
                        ],
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, s) => const Text("Couldn't load the crew."),
            ),
          ],
        ),
      ),
    );
  }
}
