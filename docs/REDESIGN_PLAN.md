# House redesign: build plan

Design: [House redesign canvas](https://claude.ai/artifact/3fDMQqFgdFfWTDh22WPefU) (4 screens; screen 3 is an interactive prototype).
Status: all eight phases are built on `redesign/today-house`. Each phase below says where it stands.

## What changes

| | Today | After the redesign |
|---|---|---|
| Tabs | House, Chores, Fridge, Settings (`CommandDock`) | **Today** and **House**, plus a separate **+** button |
| First thing you see | House dashboard: ship health, captain, leaderboard | One **Up next** card for *your* most urgent chore, with Done and Later |
| Chores | Full list screen, with completion and snooze in dialogs | Today shows yours. Tapping a chore opens a sheet with Done, Snooze, Pass and Skip |
| Fridge | Its own tab, an inventory screen | The shopping list sits on House. The full inventory is one tap deeper. Items about to expire show up on Today |
| Notes | A module on the House screen | Pinned note at the top of House, the rest listed below it |
| Rewards | Quartermaster dialog, doubloons, XP | Points button on Today opens a Rewards sheet |
| Settings | A tab | Reached from the bottom of House |
| Adding things | A separate screen or dialog for each kind | One **+** sheet: Chore / Fridge / Note |
| Notification tap | Goes to `/chores` | Opens that chore's sheet. Notifications get Done / Snooze / Pass buttons |
| Theme | Pirate (parchment, wood, gold, pirate copy) | Plain iOS-style look: system font, grouped cards, one teal accent. **No pirate theme** |

## Decisions I made (change any of them)

1. **The data model mostly stays.** No migration. The UI stops reading the pirate-only fields (`House.captainId`, `bilgeRatId`, `activeEvent`, `WeekCycle`, ship health). They stay in Firestore and get removed later.
2. **One currency, called points.** `doubloons` stays the spendable balance, shown as "points". The weekly ranking on House is computed from chores completed this week (`completedBy`, `completedAt`). `lifetimePoints` is no longer shown.
3. **Each chore has its own points.** Add `Chore.points` (int, default 10). It replaces the fixed `chorePoints` / `choreDoubloons` constants. Old chores read as 10.
4. **The store items keep their IDs and get plain names.** `veto_card` → **Pass** (hand this chore back to the house). `skip_pass` → **Skip** (skip this occurrence of a repeating chore). The prototype's multi-day **Time off** is a new feature and comes later (Phase 7b).
5. **The house you picked is remembered.** Store `lastHouseId` on the user profile. Today the app always falls back to the first house, so this is a bug fix too.
6. **No automatic clipboard reading.** On iOS 16+, reading the clipboard pops a permission prompt, which is the opposite of easy. Joining works through an invite link (deep link) or by typing or pasting the code into the field.
7. **Notification buttons open the app.** Done, Snooze and Pass bring the app forward and then make the change. That way Firestore writes never run from a background isolate.
8. **Built on Material widgets, styled like iOS.** Cupertino widgets only where they feel more native (segmented control, date picker). The system font: SF on iOS, Roboto on Android. `google_fonts` is dropped unless something else still uses it.
9. **Branch off `release/app-store-prep`.** It is one commit ahead of `main` and holds the App Store fixes. New branch: `redesign/today-house`.

## Phases

Each phase builds, passes its tests and runs on its own.

### Phase 1: Foundation (theme, shell, removing pirate)

**Status: done, committed as `78e92dd` on `redesign/today-house`.** Changes from the plan below:
- `ParchmentCard`, `PlankContainer` and `NeonButton` are kept, restyled as plain cards and a pill button, until the screens that use them are rebuilt. The rest of the old widgets are deleted.
- Today still shows the old chores list, restyled. Phase 2 replaces it.
- Dark mode is defined but stays off (`ThemeMode.light`) until the older screens stop using fixed light colors. (Turned on in Phase 8.)
- `/start` moves to Phase 5. A user with no house sees a "Join or start a house" message on House.
- `flutter build ios --simulator` fails on Xcode 27 (Flutter.framework architectures). `xcodebuild` on `ios/Runner.xcworkspace` builds fine.
- `design-system/MASTER.md`: tokens from the canvas. CLAUDE.md requires this file and it doesn't exist yet.
- Rewrite `lib/core/theme/` with light and **dark** tokens: background `#F2F2F7`/`#000000`, surface `#FFFFFF`/`#1C1C1E`, ink, secondary text, teal accent `#0A6E78`, hero `#0F2A33`, overdue `#7A2410`, points gold, pinned-note tint. Text styles: large title 32, title 26, headline 17 semibold, body 17, subhead 15, footnote 13. Radii: card 18, hero 26, sheet 32.
- New shared widgets in `lib/core/widgets/`: `GroupedList` + `ListRow`, `SectionHeader`, `PillButton`, `Avatar`, `PointsPill`, `AppSheet` (drag handle, safe area), `UndoToast` (4 s, with undo).
- Delete: `command_dock`, `parchment_card`, `plank_container`, `glass_container`, `neon_button`, `doubloon_counter`, `leaderboard_card`, `ship_health_service`.
- New `ScaffoldWithNavBar`: 2 tabs plus the floating + button. Routes: `/today`, `/house`, `/house/fridge`, `/settings`, `/start`.
- Remove pirate copy everywhere (about 30 files in `lib/` mention it). `memberNamesProvider` falls back to "Housemate" instead of "Pirate".

### Phase 1b: Brand (logo and app icon)

**Status: done on `redesign/today-house`.** The old logo (a galaxy inside a house outline, with "House" lettered under it) no longer fit the plain look.
- **Mark:** a white house with soft corners, and a teal check mark where the door would be. House plus done, which is what the app is for. No lettering inside the icon.
- **Color:** the icon background is the accent, `#0A6E78`. The splash and sign-in background is the hero navy, `#0F2A33`. Gold stays for points only, not the brand.
- **One source:** `HouseLogoPainter` in `lib/core/widgets/house_logo.dart` draws the mark in a 1024 × 1024 grid. `HouseLogo` shows it in the app. `tool/render_app_icon_test.dart` renders the PNGs from the same painter, so the icon and the in-app logo can't drift apart.
- **Files:** `assets/icon/app_icon.png` (iOS, opaque, square), `assets/icon/app_icon_foreground.png` (Android adaptive foreground, glyph at 68% so it sits inside the safe zone), `assets/images/logo.png` (rounded corners).
- **Platform icons** regenerated with `flutter_launcher_icons`. Revert its change to `ios/Runner.xcodeproj/project.pbxproj`: it sets `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS` to `AppIcon`, a known bug in that package.
- **Launch screens** (iOS storyboard, Android `launch_background`) go from white to the splash navy, so a cold start doesn't flash white.
- **Sign-in** shows the mark above the card. The splash shows it large with the word "House" under it.

To change the mark: edit `HouseLogoPainter`, then run
`flutter test tool/render_app_icon_test.dart` and `dart run flutter_launcher_icons`.

### Phase 2: Today

**Status: done, committed as `afd34ea` on `redesign/today-house`.** Changes from the plan below:
- The chore sheet is a bottom sheet, not its own route. `/today?chore=<id>` opens it, and notification taps now use that link (a piece of Phase 6 done early).
- Unassigned chores count as yours on Today. Overdue means due on an earlier day, because most due dates have no time.
- Added **All chores** (`/today/all`) at the bottom of Today: everyone's chores, open and recently done, each opening the same sheet. It replaces the old Chores list.
- *Around the house* shows chores others finished in the last 24 hours. New notes join it in Phase 3.
- Undo after Done takes the points back, and balances never go below zero, so Done → Undo can't be used to farm points.
- The editor got a **Worth** picker (5, 10, 15, 25, 40). The rest of the editor waits for Phase 4.
- Deleted `snooze_chore_dialog.dart` and `chore_list_item.dart`. `ChoreCompletionDialog` stays for "Done, with a photo or note".
- Not yet checked on a device while signed in: the Simulator only reaches sign-in without an account.
- `todayProvider`: a pure function from (my chores, now, done state) to `{hero, heroKind: next|overdue|clear, alsoToday, thisWeek, earnedToday}`. Unit-tested.
- `TodayScreen`: header (house switcher, points pill, date, greeting), hero card, *Also today*, *This week*, *Around the house* (chores completed by others in the last 24 h plus new notes).
- `ChoreSheet` (route `/today?chore=<id>`): Done · +N / Undo, snooze chips (1 hour, Tonight, Tomorrow, Pick a date…), Pass, Skip (repeating chores only), an optional photo or note on completion. Reuses the logic in the existing dialogs. The dialogs themselves are deleted.
- Add `Chore.points`. `ChoreController.completeChore` awards `chore.points`.
- The "All done" card: what you earned today, the next chore, and a link to Rewards if you can afford something.

### Phase 3: House

**Status: done, committed as `785b63b` on `redesign/today-house`.** Changes from the plan below:
- Section order is pinned notes, People, Shopping list, Notes, You: what everyone must know first, your own things last.
- People counts the past 7 days rather than the calendar week, so Monday doesn't read as zero for everyone. Tapping a person opens their next chore.
- Notes open a sheet (pin or unpin for anyone; edit and delete for the author). Notes with no title show their text as the title.
- Ticking a shopping item marks it bought and back in stock, with Undo. Marking an item Low or Out in the Fridge puts it on the list.
- The Fridge page is one list grouped by where things live, with a cart button per row and a sheet for stock, edit and delete. Its old Shopping tab is gone; the list lives on House.
- Settings is now "Profile and account": photo, name and free time save one field at a time; houses switch with a tap; sign out asks first. Account deletion is unchanged.
- The app-wide segmented control now marks the selection in the accent color; white-on-grey vanished on white sheets.
- **Moved later:** remembering the last house you opened (needs a storage package; Phase 6), a share link on the invite sheet (needs a share package; Phase 6), and new notes in Today's *Around the house* (Phase 6).

- `HouseScreen`, rewritten: house name and member count, invite button → `InviteSheet` (code, copy, share link), pinned note, People (weekly done count, next chore, points; sorted), Fridge shopping list (check off; "See everything" → inventory), Notes, and a *You* section (reminders, account → `/settings`).
- `HouseSwitcherSheet`, opened from the Today header. Saves `lastHouseId`.
- Simplify `FridgeScreen` into a pushed inventory page. Restyle `SettingsScreen` and its cards (keep account deletion and Apple token revocation as they are).

### Phase 4: The + sheet

**Status: done, committed as `b66e0b2` on `redesign/today-house`.** Changes from the plan below:
- Options are rows that open iOS-style pull-down menus, anchored under the value they change, rather than separate pickers.
- **Who** picks one person, you or Anyone; it starts on you. A chore saved with several people keeps them until you pick again.
- **When** offers Today, Tomorrow, This weekend (Monday to Thursday only), Anytime and Pick a date. A chore can now be Anytime; the old editor forced a date on one-off chores. A repeating chore with no date starts today.
- Chore ideas hide any idea that's already an open chore. Fridge suggestions are things you've bought before that aren't on the list.
- Typing the name of something you already have ("eggs") puts the existing item back on the list instead of making a second one, and says so. Place and kind are hidden then, since they'd be ignored.
- A new item you need to buy is saved as Out, so the Fridge page tells the truth until someone ticks it off.
- A note is one block of text: the first line becomes its title. Pin and priority are options under it.
- The Fridge page's own + still opens the full item form (amount, unit), for stocking up rather than shopping.
- Removed `add_edit_chore_screen`, `add_edit_note_dialog` and the unused `house_notes_module`.

- `AddSheet`: segmented Chore / Fridge / Note. One text field. Chore options are tappable rows: Repeats (none/daily/weekly/monthly, from the existing `RepeatSchedule`), Who (house members or Anyone), When (date), Points.
- Suggestions while the field is empty: for Chore, starter ideas; for Fridge, recent shopping-list names.
- Delete `add_edit_chore_screen` and `add_edit_note_dialog`. Editing reuses the same sheet, filled in.

### Phase 5: Onboarding

**Status: done, committed as `fcfae82` on `redesign/today-house`.** Changes from the plan below:
- **Where Start lives.** `/start` is one screen with four steps: choose, Join, Start, and a ready step that shows the new code with Copy. Anyone signed in with no house is sent there; Settings stays reachable so an account can still be deleted. People who already have a house reach it from the house switcher ("Join or start a house") and from Profile and account. Both used to open the old join dialog, which is deleted.
- **Join.** Six boxes over one hidden text field, so typing, delete and the long-press Paste menu all work. Pasting "Code: K7Q2XM" or a whole invite link keeps just the code. A full code looks the house up at once and shows its name, how many people and who, then a "Join <house>" button. A house you're already in says so and offers "Open <house>".
- **Start.** House name (suggested as "<first name>'s place"), who lives there (Just me / 2 / 3–4 / 5+) and the kind of home (Apartment / House) pick a starter set of 7–11 repeating chores, each with a tick to leave it out. First due dates are spread over the week so a new house doesn't open with everything due today. Living alone, the chores are yours; otherwise they're open to anyone.
- **New codes** skip 0/O and 1/I. Joining still accepts any code.
- **Sign-in.** Navy hero with the logo, then a white panel: Continue with Apple (iOS), Continue with Google, Use email instead. The email form opens in place, with Forgot password, Create an account and the friendly error messages kept. The 1.5-second splash delay is gone.
- **Router.** The redirect is a plain function, `appRedirect`, with unit tests. GoRouter is built once and refreshed when sign-in or the house list changes. The refresh waits for a microtask: refreshing during Riverpod's notification crashed sign-out ("rebuild multiple times in the same frame"), and `sign_out_test` now covers it.
- **Invite links, in-app part only.** `/join/<code>` opens Join with the code filled in, and a signed-out tap keeps the code through sign-in. **Not done:** links don't open the app yet. That needs the Associated Domains entitlement for `house-backend.web.app`, an `apple-app-site-association` file served from Hosting (the `**/.*` ignore in `firebase.json` would drop `.well-known/`), a Hosting deploy, and an Android `assetlinks.json` plus intent filter. A share button on the invite sheet comes with the share package in Phase 6.
- The Google button uses a stock "G" icon. Google's sign-in branding asks for their logo, which needs an image asset.

- `/start`: you land here when you're signed in but belong to no house. Join (6 boxes, uppercase, paste works from the keyboard menu, shows the house and its members before you confirm) or Start (house size + home type → a starter chore set, all editable).
- Move house create and join logic out of `join_house_dialog` into `HousesRepository` (`createHouse`, `joinHouse`), with tests.
- Restyle `LoginScreen`: Apple, Google, "Use email instead". Keep password reset and the friendlier error messages.
- Invite deep link `https://<hosting-domain>/join/<code>`. Needs Associated Domains plus an `apple-app-site-association` file on Firebase Hosting.

### Phase 6: Notifications

**Status: done, committed as `b31288e` on `redesign/today-house`.** Changes from the plan below:
- **Buttons.** Every chore reminder has Done, Snooze 1 hour and Pass (an iOS category and matching Android actions). Each one opens the app, which goes to `/today?chore=<id>&do=<action>` and acts there. So the usual toast with Undo shows, and Firestore is only written by the app in the foreground. A chore that's already done just says so. Pass with no Passes left opens the chore instead.
- **Wording.** `notification_quips.dart` is gone. The title is the chore's name, and the body is one plain line: "Due tomorrow by 8 PM", "Due today by 8 PM · +15 points", "Still to do today", "Due tonight · +15 points", "Overdue since yesterday". It's built in `reminder_text.dart`, with tests.
- **Done here (moved from Phase 3):**
  - Last house: the app reopens on the house you last opened on this device (`shared_preferences`, falling back to your first house).
  - Share: the invite sheet and Start's ready step have a Share button. It sends "Join <house> on House… enter the code K7Q2XM." with the code last, so pasting the whole message into Join still works. There's no link in the message yet, because links don't open the app until the Phase 5 deep-link setup is done.
  - Notes: notes housemates left in the last 24 hours show in Today's *Around the house*, and tapping one opens it.
- The demo's "Spare key" note is now 3 hours old so *Around the house* shows one.
- **Not checked on a device:** pressing the reminder buttons themselves. A reminder only fires at its set hour. The Today side of every button is covered by widget tests, and the plugin hands over the button id unchanged.

- Tapping goes to `/today?chore=<id>` (put the chore ID in the payload).
- iOS notification category with Done / Snooze 1 hour / Pass, all set to open the app. Android action buttons to match.
- Rewrite `notification_quips` in plain, short wording (e.g. "Trash goes out tonight · Due by 8 PM").

### Phase 7: Rewards

**Status: done, committed as `b7324d0` on `redesign/today-house`, both 7a and 7b.** Changes from the plan below:
- **Rewards sheet** (`lib/features/rewards/`): your balance and lifetime points, then Pass (150) and Skip (500), each showing how many you have. Buying takes two taps, App Store style: tap the price, it turns into Buy, tap again. You can't tap a price you can't afford. It opens from the points pill, the "All done" card and House → Rewards. The Quartermaster dialog is deleted.
- **Snooze Token is gone from the store.** Snoozing is free since Phase 2, so buying one did nothing. Any tokens already in people's inventories are left alone.
- **Time off** (`lib/features/time_off/`): `awayUntil` on the user profile holds the day you're back.
  - Starting it: House → You → Time off, with Just today, Through the weekend (Thursday to Sunday only), A week, or Pick a date. Every change gets an Undo toast.
  - While you're away: Today shows a time-off card with "I'm back", your reminders for chores due before your return are skipped, and House shows "Time off · Back Monday" on your row.
  - Your chores open up: a chore whose assignees are all away counts as everyone's, so it shows on housemates' Today labeled "Covering for Leo".
- **No rules change was needed.** Users can already update their own profile.
- **Known limits:**
  - Other people's time off is read with the house members list, so it updates when that reloads, not live.
  - Separately, the existing `users` rule lets anyone write any field on their own profile, points included. That's worth tightening in Phase 8.
- The demo puts Leo on time off until Sunday, so Ava sees his overdue "Mop the kitchen".

- 7a. `RewardsSheet`: balance, then Pass and Skip with buy/use buttons. Replaces `quartermaster_store_dialog`.
- 7b (optional, new feature). **Time off**: `awayUntil` on the user profile. While you're away, your chores show for everyone, your reminders stop, and Today shows the time-off card. Needs a rules change and a new repository method.

### Phase 8: Checks

**Status: done on `redesign/today-house`.** What changed:
- **Dark mode is on.** The app follows the phone's setting. The old light-only palette (`AppColors`, `AppTextStyles`) is deleted, and the photo-or-note dialog shown when finishing a chore now uses the House tokens. Toasts are a step lighter in dark mode so they stand out from dark cards.
- **Contrast:** every text color pair passes 4.5:1 in both modes except the tertiary gray in light mode (3.3:1). Finished chores used it for text, so they now use the secondary gray (5.3:1); the strike-through still marks them done. The tertiary gray is still used for chevrons and checkbox outlines, which pass the 3:1 bar for non-text.
- **New test, `test/widget/accessibility_test.dart`:** runs Flutter's tap-target (44 pt), button-label and text-contrast checks on Today, House, Rewards and Time off, in light and dark mode, top and bottom of each screen. I confirmed it fails when a color is made too light.
- **Pirate leftovers removed:**
  - The README's pirate section, replaced with a short design note.
  - The pubspec description.
  - The suggested App Store name and subtitle in `docs/APP_STORE_RELEASE.md`.
  - Code comments, and the unused `captainId`, `bilgeRatId` and `activeEvent` fields on `House`.
  - Dead files: `NeonButton`, `ParchmentCard`, `PlankContainer`, `WeekCycle` and the old `NoteListItem`.
  - The points field is still stored as `doubloons` so existing accounts keep their balance. Only the Dart name says so.
- **Not fixed: users can edit their own points.** The Firestore rule lets a signed-in user write any field on their own profile, and the app itself writes both the points and the transaction record, so no rule can tell a real award from a fake one. The fix is to award and spend points in a Cloud Function and lock those fields in the rules. That's a server change with its own deploy, left as a follow-up.
- **Not done here:** invite links that open the app (`/join/<code>`, from Phase 5) need Associated Domains on the Apple developer account and an `apple-app-site-association` file on Firebase Hosting, so invites still share the code as text.

The original plan for this phase:
- Rewrite `navigation_test`, `chores_screen_test` → `today_screen_test`, and add `house_screen_test`, `add_sheet_test`. Keep the existing repository and unit tests passing.
- The CLAUDE.md checklist: 44 pt touch targets, loading states for every Firestore call, contrast ≥ 4.5:1 in light **and** dark, safe areas, AnimationController transitions (sheet, toast, hero swap, check-off).
- Run each phase in the iOS Simulator and compare it against the canvas.

## Order and size

| Phase | Depends on | Rough size |
|---|---|---|
| 1 Foundation | none | M |
| 1b Brand | 1 | S |
| 2 Today | 1 | L |
| 3 House | 1 | L |
| 4 + sheet | 1 | M |
| 5 Onboarding | 1 | M (+ deep link setup) |
| 6 Notifications | 2 | S–M |
| 7a Rewards | 1 | S |
| 7b Time off | 2, 3 | M |
| 8 Checks | all | M |

Phases 2, 3, 4, 5 and 7a can be built in parallel once Phase 1 is done, because they touch separate files.

## Out of scope, worth fixing separately

- **Users can write their own points.** `firestore.rules` lets a user update their own `users/{uid}` document, including `doubloons` and `inventory`, so the client can hand itself points. Awarding points and buying items should move to Cloud Functions (`functions/` still holds the old JS setup).
- Removing the unused pirate fields from Firestore documents once the redesign ships.
