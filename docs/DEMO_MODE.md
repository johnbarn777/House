# Demo mode

Runs House signed in as a sample user, **Ava**, in a sample house, **The Lighthouse**, with no account and no network. Use it to look around and try flows in the Simulator.

## Run it

With a simulator booted:

```bash
./tool/run_demo_ios.sh
```

That builds `demo/main.dart` instead of `lib/main.dart`, installs it on the booted simulator and opens it. To pick a simulator, pass its UDID:

```bash
./tool/run_demo_ios.sh 7CA3FC89-1A2C-49EE-9B48-FD5C44E90588
```

If `flutter run` works on your machine, this does the same with hot reload:

```bash
flutter run -t demo/main.dart
```

(On Xcode 27, `flutter build ios --simulator` currently fails with a Flutter.framework architecture error, which is why the script calls `xcodebuild` directly.)

## What you get

- A "DEMO" ribbon in the bottom-left corner, so it's never mistaken for the real app.
- Four people (Ava, Sam, Priya, Leo), 340 points, one Pass and one Skip.
- An overdue chore, chores due today, one already done, a week of upcoming chores, one with no date, and two chores that others finished recently.
- Three notes (one pinned), a fridge with a shopping list, and a second house so the house switcher appears.

Everything works against an in-memory database: completing chores, Undo, snoozing, Pass, Skip, notes, the fridge and Rewards. **Quitting the app resets everything.** Dates are relative to today, so the overdue and today chores always make sense.

Sign out shows the sign-in screen. Signing in there with anything (nothing is checked) goes straight back to the demo.

## What doesn't work

- Profile photo upload: it needs real Firebase Storage.
- Deleting the account: it does nothing.
- Joining another house by code: there are only the two sample houses.

## How it's kept safe

- `demo/main.dart` sits outside `lib/`. Release builds compile `lib/main.dart`, which never imports it, so the bypass isn't in the App Store binary.
- It refuses to start in a release build (`kReleaseMode`).
- It swaps in an in-memory database through `firestoreProvider` (`lib/core/providers/firebase_providers.dart`). App code should always reach Firestore through that provider, never through `FirebaseFirestore.instance`, or demo writes would go to the real project.
- `test/unit/demo_seed_test.dart` checks that the sample data still loads into the app's models.

To change the sample data, edit `seedDemoHouse` in `demo/main.dart`.
