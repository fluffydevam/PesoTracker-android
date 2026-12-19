# PesoTrack

A simple, offline personal expense tracker for Android, built with Flutter.
All amounts are in Philippine pesos (₱) and everything is stored on the phone —
there is no account, cloud sync, or internet permission required.

## Features

- **Overview** — monthly balance, income, and expenses; spending by category;
  five most recent transactions; and a monthly budget card with a progress bar.
- **Transactions** — an interactive monthly calendar highlights days with
  transactions. Tap a date to see that day's entries and totals, or an empty
  past day to add a transaction pre-dated to it; tap it again or choose
  **Show all days** to return to the month. Browse by month, search
  notes/categories/amounts, filter by expenses or income, swipe left to delete
  (with Undo), and tap a row to edit.
- **Add / edit transactions** — expense or income, amount, preset category,
  date (today or earlier), and an optional note.
- **Monthly budget** — one recurring overall budget for expenses only. Set,
  change, or remove it from the Overview card or Settings.
- **Settings** — manage the budget, see where data is stored, and erase all data
  after a confirmation step.

## Preset categories

- **Expenses:** Food & Dining, Groceries, Transport, Bills & Utilities, Load &
  Internet, Shopping, Health, Entertainment, Education, Rent, Other.
- **Income:** Salary, Allowance, Freelance, Gift, Other Income.

## Running on your Android phone

1. Enable **Developer options → USB debugging** on the phone and connect it to
   the computer with a USB cable. Allow the debugging prompt on the phone.
2. Check that the phone is detected:

   ```powershell
   flutter devices
   ```

3. Run the app on the phone (debug build):

   ```powershell
   flutter run
   ```

4. To build an installable release APK instead:

   ```powershell
   flutter build apk --release
   ```

   The APK is written to `build\app\outputs\flutter-apk\app-release.apk`.
   Copy it to the phone and open it to install (you may need to allow installing
   from unknown sources for the file manager).

   The Android package ID is `io.github.fluffydevam.pesotrack`. Release builds
   are signed with a local release keystore configured through the git-ignored
   `android/key.properties` file (see below).

## Release signing

`android/app/build.gradle.kts` reads the release signing settings from
`android/key.properties`, which is local-only and must never be committed:

```properties
storePassword=<your store password>
keyPassword=<your key password>
keyAlias=pesotrack
storeFile=C:/path/to/pesotrack-release.jks
```

The keystore itself also lives outside this repository. Back up both the
keystore and its passwords: every future update to
`io.github.fluffydevam.pesotrack` must be signed with the same key.

## Development

```powershell
flutter pub get                    # install dependencies
flutter analyze                    # static analysis
flutter test                       # unit and widget tests
dart format lib test               # format code
dart run flutter_launcher_icons    # regenerate Android launcher icons
```

## Branding and theme

The colors are sampled from the app artwork in `assets/icon/`:

- Source image: `assets/PesoTrackIcon.jpeg` (a navy tile with an ocean-teal
  glow, a gold peso coin mascot, a mint up arrow, and a coral down arrow).
- Generated launcher assets: `assets/icon/pesotrack_icon.png` (full-bleed
  square icon) and `assets/icon/pesotrack_icon_foreground.png` (adaptive icon
  foreground). `flutter_launcher_icons` turns these into the Android mipmaps and
  adaptive icon configured in `pubspec.yaml`.
- App theme: `lib/core/app_theme.dart` holds the light and dark color schemes —
  ocean navy `#1B5876` as primary, coin gold `#A56A12` as secondary, leaf green
  `#3E8C69` as tertiary, mint for income, coral for expenses, and a deep navy
  dark mode. The balance card uses the icon's navy-to-teal gradient with gold
  accents, and the preset category colors in
  `lib/models/transaction_category.dart` come from the same palette.

## How it works

- `lib/main.dart` loads `SharedPreferences`, restores the ledger, and starts the
  app.
- `lib/data/transaction_repository.dart` persists all transactions and settings
  as a single versioned JSON document under the key `peso_track.ledger.v1`.
  Corrupt entries are skipped, and malformed storage falls back safely to an
  empty ledger.
- `lib/state/expense_controller.dart` holds app state. Every change is saved to
  storage first and committed in memory only if the save succeeds; rapid changes
  are queued so none are lost.
- Money is stored as integer centavos to avoid floating-point rounding errors
  (`lib/core/money.dart`).
- Screens live in `lib/screens/`, reusable widgets in `lib/widgets/`, and data
  models in `lib/models/`.

## Current scope (v1)

Included: expense/income tracking, preset categories, notes, backdating,
edit/delete with Undo, monthly summary, category breakdown, and one overall
monthly budget.

Not included yet: custom categories, per-category budgets, recurring entries,
export/import, receipt photos, multiple currencies, and localization.
