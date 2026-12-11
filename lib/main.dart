import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'firebase_options.dart';
import 'core/providers/auth_provider.dart';
import 'core/providers/houses_provider.dart';
import 'core/services/users_repository.dart';
import 'features/chores/providers/chores_provider.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/houses/screens/house_screen.dart';
import 'features/chores/screens/chores_screen.dart';
import 'features/fridge/screens/fridge_screen.dart';
import 'features/fridge/screens/add_edit_fridge_item_screen.dart';
import 'features/fridge/models/fridge_item.dart';
import 'features/chores/models/chore.dart';
import 'features/settings/screens/settings_screen.dart';
import 'core/providers/user_provider.dart';
import 'core/services/house_memory.dart';
import 'core/utils/reminder_text.dart';
import 'features/today/today_screen.dart';
import 'features/onboarding/start_screen.dart';
import 'core/models/house.dart';
import 'core/navigation/app_shell.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Enable offline persistence for Firestore
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  final houseMemory = await HouseMemory.load();
  runApp(
    ProviderScope(
      overrides: [houseMemoryProvider.overrideWithValue(houseMemory)],
      child: const MyApp(),
    ),
  );
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh();
  ref.listen(authStateProvider, (_, _) => refresh.ping());
  ref.listen(housesProvider, (_, _) => refresh.ping());
  ref.onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/today',
    refreshListenable: refresh,
    redirect: (context, state) => appRedirect(
      ref.read(authStateProvider),
      ref.read(housesProvider),
      state.uri,
    ),
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/start',
        builder: (context, state) =>
            StartScreen(code: state.uri.queryParameters['code']),
      ),
      GoRoute(
        path: '/join/:code',
        redirect: (context, state) => Uri(
          path: '/start',
          queryParameters: {'code': state.pathParameters['code']},
        ).toString(),
      ),
      ShellRoute(
        builder: (context, state, child) {
          return ScaffoldWithNavBar(child: child);
        },
        routes: [
          GoRoute(
            path: '/today',
            builder: (context, state) {
              final q = state.uri.queryParameters;
              return TodayScreen(
                choreId: q['chore'],
                action: ReminderAction.fromId(q['do']),
                tapKey: q['t'],
              );
            },
            routes: [
              GoRoute(
                path: 'all',
                parentNavigatorKey: _rootNavigatorKey,
                builder: (context, state) => const ChoresScreen(),
              ),
            ],
          ),
          GoRoute(
            path: '/house',
            builder: (context, state) => const HouseScreen(),
            routes: [
              GoRoute(
                path: 'fridge',
                parentNavigatorKey: _rootNavigatorKey,
                builder: (context, state) => const FridgeScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/fridge/add',
        builder: (context, state) => const AddEditFridgeItemScreen(),
      ),
      GoRoute(
        path: '/fridge/edit',
        builder: (context, state) =>
            AddEditFridgeItemScreen(item: state.extra as FridgeItem),
      ),
    ],
  );
});

/// Where to send someone before showing [uri]:
/// - signed out: the sign-in screen, keeping an invite code if there is one;
/// - signed in with no house: Start (Settings stays reachable for account
///   deletion);
/// - otherwise wherever they were going.
String? appRedirect(
  AsyncValue<User?> auth,
  AsyncValue<List<House>> houses,
  Uri uri,
) {
  if (auth.isLoading && !auth.hasValue) return null;
  final path = uri.path;
  final joinCode = path.startsWith('/join/')
      ? path.substring('/join/'.length)
      : uri.queryParameters['join'];

  if (auth.value == null) {
    if (path == '/login') return null;
    return joinCode == null
        ? '/login'
        : Uri(path: '/login', queryParameters: {'join': joinCode}).toString();
  }
  if (path == '/login') {
    return joinCode == null
        ? '/today'
        : Uri(path: '/start', queryParameters: {'code': joinCode}).toString();
  }

  final noHouse =
      houses.hasValue && !houses.isLoading && houses.requireValue.isEmpty;
  if (noHouse &&
      path != '/start' &&
      path != '/settings' &&
      !path.startsWith('/join/')) {
    return '/start';
  }
  return null;
}

/// Tells GoRouter to re-run [appRedirect]. Deferred to a microtask so the
/// redirect never reads providers while Riverpod is still notifying, which
/// would rebuild them twice in one frame (seen on sign-out).
class _RouterRefresh extends ChangeNotifier {
  bool _pending = false;
  bool _disposed = false;

  void ping() {
    if (_pending || _disposed) return;
    _pending = true;
    scheduleMicrotask(() {
      _pending = false;
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  @override
  void initState() {
    super.initState();
    _setupNotifications();
  }

  Future<void> _setupNotifications() async {
    final notificationService = ref.read(notificationServiceProvider);
    await notificationService.initialize();

    _syncReminders();

    // Today opens the chore, or does what the button said (Done, Snooze,
    // Pass) so the usual toast with Undo shows. `t` makes each tap new.
    notificationService.onNotificationTap.listen((tap) {
      if (ref.read(authStateProvider).value == null) return;
      ref
          .read(routerProvider)
          .go(
            Uri(
              path: '/today',
              queryParameters: {
                'chore': tap.choreId,
                if (tap.action != ReminderAction.open) 'do': tap.action.id,
                't': '${DateTime.now().millisecondsSinceEpoch}',
              },
            ).toString(),
          );
    });
  }

  /// Makes reminders match your chores, skipping any while you're away.
  void _syncReminders() {
    final user = ref.read(authStateProvider).value;
    final chores = ref.read(choresProvider).value;
    if (user == null || chores == null) return;
    ref
        .read(notificationServiceProvider)
        .syncChoreReminders(
          chores,
          user.uid,
          awayUntil: ref.read(currentUserProvider).value?.awayUntil,
        );
  }

  Future<void> _onSignedIn(User user) async {
    try {
      await ref.read(usersRepositoryProvider).ensureUserProfile(user);
    } catch (e) {
      debugPrint('Could not create user profile: $e');
    }
    await ref.read(notificationServiceProvider).requestPermissions();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    ref.listen<AsyncValue<User?>>(authStateProvider, (previous, next) {
      final previousUser = previous?.value;
      final user = next.value;
      if (user != null && user.uid != previousUser?.uid) {
        _onSignedIn(user);
      } else if (user == null && previousUser != null) {
        ref.read(currentHouseIdProvider.notifier).setHouseId(null);
        ref.read(notificationServiceProvider).cancelAll();
      }
    });

    ref.listen<AsyncValue<List<House>>>(housesProvider, (_, next) {
      final houses = next.value;
      if (houses == null) return;
      final current = ref.read(currentHouseIdProvider);
      final stillMember = houses.any((h) => h.id == current);
      if (!stillMember) {
        ref
            .read(currentHouseIdProvider.notifier)
            .setHouseId(
              pickHouse([
                for (final h in houses) h.id,
              ], ref.read(houseMemoryProvider).lastHouseId),
            );
      }
    });

    ref.listen<AsyncValue<List<Chore>>>(
      choresProvider,
      (_, _) => _syncReminders(),
    );
    ref.listen<DateTime?>(
      currentUserProvider.select((u) => u.value?.awayUntil),
      (_, _) => _syncReminders(),
    );

    return MaterialApp.router(
      title: 'House',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      // Older screens still use fixed light colors, so dark mode stays off
      // until they're rebuilt (redesign Phases 2–3).
      themeMode: ThemeMode.light,
      routerConfig: router,
    );
  }
}
