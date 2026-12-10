# House design system

Source of truth for the redesign. Visual spec: [House redesign canvas](https://claude.ai/artifact/3fDMQqFgdFfWTDh22WPefU).
Code: `lib/core/theme/house_tokens.dart` (colors, spacing, radii, motion) and `lib/core/theme/house_text.dart` (type).

There is no pirate theme. Don't bring back pirate words (doubloons, crew, captain, Quartermaster, Shore Leave) or pirate visuals.

## Principles

1. **Each screen answers one question.** Today: *what should I do now?* House: *what's going on with the house?*
2. **The most likely next action is the biggest thing on screen.** Everything else is quieter.
3. **Plain words.** "Done", "Later", "Points", "Pass", "Skip". No jargon.
4. **Nothing happens silently.** Every Firestore call shows progress. Every change that can be undone offers Undo for 4 seconds.
5. **Use the platform.** The system font (SF on iOS), grouped lists, sheets with a drag handle, safe areas.

## Brand

- **Mark:** a white house with soft corners and a check mark for a door. Draw it with `HouseLogo` (or `HouseLogoPainter`). Never use a bitmap of it inside the app.
- **Icon:** the mark on the accent, `#0A6E78`, filling the square. iOS rounds the corners. Android uses `assets/icon/app_icon_foreground.png` on an accent background.
- **Splash and sign-in:** hero navy `#0F2A33` behind the mark, with white text.
- **Wordmark:** "House" in the system font, bold, tight tracking (-0.5). There is no custom logotype.
- **Clear space:** at least a quarter of the mark's size on every side. Smallest in-app size is 28 pt.
- The PNGs are rendered from the painter (`tool/render_app_icon_test.dart`). Don't edit them by hand.

## Color

Read colors through `context.colors` (a `HouseColors` ThemeExtension). Never hardcode hex values in widgets.

| Token | Light | Dark | Use |
|---|---|---|---|
| background | #F2F2F7 | #000000 | Screen background |
| surface | #FFFFFF | #1C1C1E | Cards, grouped lists, sheets |
| surfaceSecondary | #F2F2F7 | #2C2C2E | Fields and segments inside a surface |
| ink | #111114 | #F2F2F7 | Primary text |
| inkSecondary | #6B6B73 | #A1A1A8 | Meta text (≥ 4.5:1 on background and surface) |
| inkTertiary | #8E8E93 | #8E8E93 | Completed or disabled text only |
| separator | #E5E5EA | #38383A | Row dividers |
| accent | #0A6E78 | #4FB8C1 | Primary actions, selection, links |
| onAccent | #FFFFFF | #062A2E | Text on accent |
| accentSoft | #E3F2F1 | #12373B | Selected tab, soft chips |
| hero | #0F2A33 | #12333D | Up next card |
| overdue | #7A2410 | #8C2B12 | Overdue card |
| onHero | #FFFFFF | #FFFFFF | Text on hero and overdue |
| points | #8A5A0B | #E8B339 | "+20" labels |
| coin | #E8B339 | #E8B339 | Points icon fill |
| pinned / onPinned | #FFF6DB / #3D2A05 | #3A2F12 / #FFE9A8 | Pinned note |
| away / onAway | #E3EEF7 / #14304D | #1B2C3D / #CFE3F5 | Time-off card |
| danger | #C62828 | #FF6B5E | Destructive actions |

Avatars cycle through `HouseColors.avatarPalette`, picked by a hash of the member id.

## Type (system font)

| Style | Size / line | Weight | Use |
|---|---|---|---|
| largeTitle | 32 / 38 | 700, -0.6 tracking | Screen title |
| title | 26 / 31 | 700 | Hero chore title, sheet title |
| title2 | 20 / 25 | 700 | Section header |
| headline | 17 / 22 | 600 | Buttons, emphasized rows |
| body | 17 / 22 | 400 | Row titles |
| callout | 16 / 21 | 400 | Secondary rows |
| subhead | 15 / 20 | 400 | Meta lines, sheet body |
| footnote | 13 / 18 | 400 | Row subtitles, timestamps |
| eyebrow | 12 / 16 | 700, uppercase, +1.0 tracking | Labels such as "UP NEXT" |

## Spacing, radius, motion

- Spacing scale: 4, 8, 12, 16, 20, 24, 28. Screen side padding is 16. Sections are 28 apart. A section header is 10 above its card.
- Radius: row group 18, hero card 26, sheet 32 (top corners), pill = height ÷ 2, field 14, segment 10.
- Touch targets ≥ 44×44. Rows are ≥ 52 tall, primary buttons 50–52.
- Motion: 200 ms ease-out for state changes, 280 ms for sheets and toasts, check-off 180 ms. Use AnimationController or implicit animations. Never change instantly.
- Elevation: none on cards, which sit on the background tint. A soft shadow only on floating elements (tab bar, + button, toast, hero card).

## Navigation

- Two tabs, **Today** and **House**, in a floating pill-shaped bar, plus a separate round **+** button on the right.
- Settings, the Fridge inventory and Rewards are pushed pages or sheets, never tabs.
- A notification tap opens the chore it's about.

## Components (`lib/core/widgets/`)

`GroupedList` + `ListRow`, `SectionHeader`, `PillButton` (filled / tinted / plain), `HouseAvatar`, `PointsPill`, `showHouseSheet` (sheet with drag handle and safe area), `showUndoToast`, `HouseTabBar`.
