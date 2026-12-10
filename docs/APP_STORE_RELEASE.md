# App Store release checklist

The code side is ready: release build compiles, analyzer is clean, tests pass, and the app launches on the iOS 27 simulator. What's left needs your Apple and Firebase accounts.

## 1. Apple Developer: bundle ID and capability

The iOS target now uses **`com.house.app`**, matching the Firebase iOS app and the Android app. (It used to be `com.house.flutterApp`, which didn't match Firebase and would have broken Sign in with Apple.)

1. Open `ios/Runner.xcworkspace` in Xcode → Runner target → *Signing & Capabilities*.
2. With automatic signing on team `8GD729CUPP`, Xcode registers `com.house.app` and the **Sign in with Apple** capability (from `Runner/Runner.entitlements`).
3. If Xcode says the bundle ID is unavailable (bundle IDs are unique across all developers), pick one you own, e.g. `com.<yourname>.house`, then:
   - change `PRODUCT_BUNDLE_IDENTIFIER` in Xcode,
   - add a matching iOS app in the Firebase console, and
   - run `flutterfire configure` to regenerate `GoogleService-Info.plist` and `lib/firebase_options.dart`.

## 2. Firebase console

- **Authentication → Sign-in method:** enable **Apple** (no Services ID is needed for native iOS sign-in). Email/Password and Google should already be on.
- **Authentication → Settings → User actions:** keep "Email enumeration protection" on.

## 3. Publish the legal pages and the new security rules

1. Replace `SUPPORT_EMAIL` in `legal/privacy.html` and `legal/support.html` with a support address you're happy to make public.
2. Deploy the rules and pages together. The new house-joining flow depends on the new rules, so deploy them **before** the app ships:

```bash
firebase deploy --only firestore:rules,storage,hosting
```

The pages will then be live at:
- Privacy policy: https://house-backend.web.app/privacy.html
- Support: https://house-backend.web.app/support.html

The app links to these URLs (`lib/core/constants/app_links.dart`).

## 4. App Store Connect

Create the app (bundle ID from step 1), then fill in:

| Field | Suggested value |
| --- | --- |
| Name | "House" is almost certainly taken. Try something like **House: Chores & Crew** |
| Subtitle | Split chores. Keep the ship afloat. |
| Category | Lifestyle (secondary: Productivity) |
| Age rating | 4+ (no objectionable content; house notes are private to the house) |
| Privacy Policy URL | https://house-backend.web.app/privacy.html |
| Support URL | https://house-backend.web.app/support.html |
| Price | Free, no in-app purchases (doubloons are earned only) |

**App Privacy (nutrition label).** No tracking. Data linked to the user, used only for App Functionality:
- Contact Info → Email Address
- Contact Info → Name (display name)
- User Content → Photos or Videos (profile and chore photos)
- User Content → Other User Content (chores, notes, fridge items)
- Identifiers → User ID

**Export compliance** is already answered: `ITSAppUsesNonExemptEncryption = NO` in `Info.plist`.

**Screenshots:** iPhone 6.9" (1320×2868) is required. The app is iPhone-only and portrait-only, so no iPad screenshots are needed.

**App Review notes:** reviewers need to sign in. Create a dedicated review account (email + password) that is already in a house with a few chores, notes and fridge items, and put its credentials in *App Review Information*. Mention that Sign in with Apple and Google are also available, and that account deletion is in *Settings (Helm) → Delete account*.

## 5. Build and upload

Bump the build number for every upload (`version:` in `pubspec.yaml`, e.g. `1.0.0+2`), then:

```bash
flutter build ipa --release
```

Upload `build/ios/ipa/*.ipa` with the Transporter app, or open `build/ios/archive/Runner.xcarchive` in Xcode → Organizer → *Distribute App*. Test through TestFlight on a real device before submitting.

## What changed for release (summary)

**App Review blockers fixed**
- Crash on launch on iOS 27: adopted the UIScene lifecycle (`AppDelegate.swift`, `Info.plist`).
- Sign in with Apple added (guideline 4.8, required because Google sign-in is offered).
- In-app account deletion, including Sign in with Apple token revocation (guideline 5.1.1(v)).
- Privacy policy and support pages, linked from the login screen and Settings.
- Placeholder "Feature locked" buttons removed.
- App name, icon, bundle ID, iOS 15 minimum, portrait iPhone only, camera/photo permission text, export-compliance key.
- Removed unused push-notification background modes (no push entitlement, which App Store Connect would flag).

**Broken features fixed**
- Joining a house by code was blocked by Firestore rules.
- Crew list showed raw user IDs; names now come from profiles (rules allow housemates to read profiles, which no longer hold email).
- Profiles were never created on sign-up, so points and doubloons silently failed. Name edits were saved to a field the app didn't read.
- Chores couldn't be assigned to anyone; there's now a crew picker.
- Reminders only fired on the device that created a chore, for every chore. They now sync on every device for chores assigned to that person, within iOS's 64-notification limit, and tapping one opens the Chores tab.
- Undoing a repeating chore left a duplicate next occurrence; completing an overdue repeating chore created another overdue one.
- Veto Card and Shore Leave could be bought but not used. Swipe a chore left to use them.
- The house code is now shown with a copy button so you can invite housemates.
- Storage rules let any signed-in user overwrite any file. Now restricted to images under 10 MB, and profile photos can only be written by their owner.

## Known limitations (fine for v1, worth a follow-up)

- Points and doubloons are written by the client, so a determined user could edit their own balance. Moving awards into a Cloud Function would fix that.
- `functions/index.js` targets an old data model (`nextDueAt`, sub-collection chores) and isn't used by the app. Don't deploy it as-is.
- Anyone with a house's 6-character code can join it. Fine for roommates, but there's no way to remove a member or rotate the code yet.
- The icon is upscaled from a 681 px logo. A 1024 px original would be sharper.
- Android release prep (signing, Play listing) wasn't part of this pass.
