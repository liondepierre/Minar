# Minar Mobile (Flutter)

> **Pure, distraction-free Islamic prayer times for Android & iOS.**
> Zero ads, zero bloat, battery-first, and 100% Diyanet-accurate.

---

## Principles

1. **No Ads, Ever**: No banners, no interstitial popups, no tracking SDKs.
2. **Timeless Dignified Aesthetic**: Deep twilight midnight gradient (`#0D1B2A` → `#050B14`), warm champagne gold highlights (`#FFDE99`), and clean typography.
3. **Diyanet Accuracy**: Uses pre-computed official Diyanet tables directly (`ezanvakti.imsakiyem.com`) to prevent high-latitude angle drift. Fallback to AlAdhan for MWL, ISNA, Makkah, and Egypt.
4. **Offline First**: Caches schedules locally in `SharedPreferences`. Works completely without internet after sync.
5. **Battery Respect**: Only ticks a lightweight 1s/30s timer in the foreground. Notifications are scheduled via native alarms, requiring zero background RAM consumption.

---

## Project Structure

```
minar_mobile/
├── lib/
│   ├── main.dart                  # App entry point & system UI theming
│   ├── models/
│   │   ├── calculation_method.dart# Diyanet, MWL, ISNA, Makkah, Egypt
│   │   ├── prayer_schedule.dart   # Schedule, Item, and NextPrayer models
│   │   └── prayer_type.dart       # Turkish & Arabic transliterations
│   ├── services/
│   │   ├── diyanet_service.dart   # Diyanet official API integration
│   │   ├── aladhan_service.dart   # AlAdhan astronomical API fallback
│   │   ├── storage_service.dart   # SharedPreferences offline persistence
│   │   └── notification_service.dart # Local prayer alerts
│   ├── state/
│   │   └── prayer_controller.dart # Reactive store (ChangeNotifier)
│   └── ui/
│       ├── theme.dart             # Minar Midnight & Gold design system
│       ├── screens/
│       │   └── home_screen.dart   # Hero countdown & prayer table
│       └── widgets/
│           ├── countdown_card.dart# Hero countdown card with live seconds
│           ├── prayer_tile.dart   # Daily prayer row with active highlight
│           └── settings_sheet.dart# Location, Method, & Language sheet
├── assets/
│   └── icon/                      # Minar Master App Icon (2048x2048)
└── scripts/
    ├── generate_icons.sh          # Slices icon into Android & iOS folders
    └── self_check.dart            # Standalone logic & API validation
```

---

## Android home screen widgets

Minar offers five resizable widgets: Next Prayer Hero, Daily Timeline,
Schedule Dashboard, Celestial Arc, and Glance Pill. Open Minar to load prayer
times, then add a widget from your launcher's widget picker. Widget themes and
labels, accent, and text size can be changed in Minar's settings. Launcher
previews use sample prayer times; the widgets use your saved schedule. Larger
text may require resizing a widget; the dashboard and timeline use available
space for larger prayer names and times. Compact timelines prioritize prayer
times over the optional header when the largest text sizes are selected. The glass
theme is translucent; Android home screen widgets cannot blur the wallpaper
behind them. The app's Frosted Glass theme uses an opaque dark approximation.
The dashboard and timeline highlight the current prayer period; the hero
continues to show the next prayer.

The previous Android widgets were replaced. After updating, remove any old
Minar widgets and add the new widgets again. Widgets use cached prayer times
and ask you to open Minar when the saved schedule no longer covers today.
Prayer-boundary updates can be delayed if Android restricts exact alarms.

## Android pinned notification

After a phone restart, Minar restores future prayer alerts but skips alerts
whose scheduled times passed while the phone was off.

The notification settings provide compact, schedule, system, and lock-screen
styles, plus theme, accent, and prayer-label choices. The system style follows
Android's own notification appearance. A native countdown runs without a
background Dart timer; cached schedules refresh the notification at prayer
times and midnight and restore it after reboot. Open the app to refresh an
expired schedule. Exact-alarm restrictions can delay updates. The notification
also has an Unpin action that turns off persistence.

Android decides whether notifications appear expanded. On Android 14 and
newer, ongoing notifications may be swiped away; Minar attempts to restore
them when Android reports the dismissal. System notification settings or
permissions can prevent restoration.

---

## Getting Started

### 1. Install Flutter (if not yet installed)
```bash
brew install --cask flutter
flutter doctor
```

### 2. Install Dependencies
```bash
cd /Users/yma/dev/minar_mobile
flutter pub get
```

### 3. Run on Android or iOS
* **Android (Device or Emulator):**
  ```bash
  flutter run
  ```
* **iOS Simulator:**
  ```bash
  open -a Simulator
  flutter run
  ```

---

## Building for the Google Play Store

When you are ready to upload to your Android Developer Account:

1. **Build App Bundle (AAB):**
   ```bash
   flutter build appbundle --release
   ```
   The production bundle will be generated at:
   `build/app/outputs/bundle/release/app-release.aab`

2. **Build Standalone APK (for testing or direct transfer):**
   ```bash
   flutter build apk --release
   ```
   The output APK will be at:
   `build/app/outputs/flutter-apk/app-release.apk`
