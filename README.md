<div align="center">

# Minar (مَنَارَة)
### Fast, Privacy-Focused Islamic Prayer Times & Native Widgets

**Minar** is a lightweight, ad-free, battery-conscious Islamic prayer times app for **Android** and **macOS Menu Bar**. It fetches official Diyanet timetables and AlAdhan schedules, caches up to 31 days locally for offline use, and drives live countdowns, persistent Android shade timetables, and five native home screen widgets.

<br/>

[![GitHub Release](https://img.shields.io/github/v/release/liondepierre/Minar?color=4ADE80&logo=github&style=flat-square)](https://github.com/liondepierre/Minar/releases)
[![Platform](https://img.shields.io/badge/platforms-Android%20%7C%20macOS-E8C582?style=flat-square)](#platforms)
[![License](https://img.shields.io/badge/license-MIT-blue?style=flat-square)](LICENSE)
[![Battery](https://img.shields.io/badge/battery-event--driven%20alarms-emerald?style=flat-square)](#privacy--battery-architecture)
[![Privacy](https://img.shields.io/badge/privacy-no%20tracking%20%2F%20offline%20cache-60A5FA?style=flat-square)](#privacy--battery-architecture)

<br/>

</div>

---

## 📱 Minar for Android

Built with Flutter and native Kotlin/Java AppWidget providers, WorkManager refresh, and notification receivers.

### Key Highlights
- **5 Native Home Screen Widgets** (Glance):
  - **Hero Card**: Next prayer, countdown, progress indicator, and Hijri date.
  - **Timeline**: Daily prayer times row with next-prayer highlight.
  - **Dashboard**: Full daily prayer schedule with Arabic labels (`الفجر`, `الشروق`, `الظهر`, `العصر`, `المغرب`, `العشاء`).
  - **Arc**: Compact progress arc toward the next prayer.
  - **Pill**: Minimal single-row widget.
- **Widget Customization**:
  - Themes, accents, text sizes, optional headers, dual labels, Arabic script, and Hijri date toggles.
  - Coalesced alarm scheduling restricted to placed widgets only (up to 3 days ahead).
- **Pinned Notification Shade**:
  - Optional persistent notification showing the next prayer or full schedule with native `Chronometer` countdowns and XML progress bars.
  - Respects user swipe-to-dismiss on Android 14+ (API 34+).
- **Offline Cache & Background Renewal**:
  - Caches up to 31 days of fetched schedules locally in `SharedPreferences`.
  - A periodic WorkManager job (every 3 days, connected, battery not low) renews schedules when 7 or fewer days remain and rolls forward native prayer alerts and widget transition alarms without waking the Flutter engine.
- **Two Android Distribution Flavors**:
  - **`direct`** (GitHub Releases APK): includes optional in-app APK update checks and `REQUEST_INSTALL_PACKAGES`.
  - **`play`** (Google Play): excludes `REQUEST_INSTALL_PACKAGES` and routes update checks to the Play Store listing.
- **Full App Theming & Offline Fonts**:
  - Multiple themes and accents using local system font stacks with zero runtime font downloads.

---

## 🖥️ Minar for macOS (Menu Bar)

A native Swift menu bar application for macOS.
- **Glanceable Countdown**: Shows remaining time to the next prayer in the macOS menu bar.
- **Dropdown Schedule**: Click the menu bar item to view the full day's times and tomorrow's Fajr transition.
- **Timer Coalescing**: Uses minute-aligned timers with tolerance for macOS App Nap efficiency.
- **Launch at Login**: Optional start on login via `SMAppService`.

---

## 🕌 Calculation Methods

| Method | Region & Accuracy |
|---|---|
| **Diyanet (Türkiye)** *(Default)* | Türkiye, Balkans, Denmark, Germany, and across Europe |
| **Muslim World League** | United Kingdom, Western Europe, Far East |
| **ISNA** | North America (USA & Canada) |
| **Umm Al-Qura (Makkah)** | Saudi Arabia, Gulf Countries |
| **Egyptian General Authority** | Egypt, North Africa, Middle East |

*Diyanet schedules are fetched from `ezanvakti.imsakiyem.com`; other calculation methods use `api.aladhan.com` with coordinates rounded to 3 decimal places. Fetched schedules are cached locally for offline operation.*

---

## 📦 Installation & Download

### Android
Download the latest direct APK (`Minar-v1.5.5-android.apk` or newer) from [GitHub Releases](https://github.com/liondepierre/Minar/releases):
1. Tap the downloaded APK to install (enable "Install unknown apps" if prompted).
2. Long-press your home screen to add any of the 5 Minar widgets.

### macOS
1. Download **`Minar.dmg`** from [GitHub Releases](https://github.com/liondepierre/Minar/releases).
2. Drag **`Minar`** into your **Applications** folder.
3. Launch Minar from Applications or Spotlight.

---

## 🔒 Privacy & Battery Architecture

- **No tracking, no analytics, no ads, no accounts**: See [PRIVACY.md](PRIVACY.md) for the full list of external HTTPS endpoints used for schedules, location lookup, city search, and optional direct-build update checks.
- **Coarse Location**: Optional Android device location uses `ACCESS_COARSE_LOCATION` only (Wi-Fi/cell, no GPS hardware). Coordinates sent to external APIs are rounded to 3 decimal places (~100 m).
- **Event-Driven Scheduling**: No continuous polling loops. Transition alarms wake at prayer boundaries only for placed widgets and enabled alerts, falling back to inexact alarms when exact alarm permission is unavailable.

---

## 🛠️ Building from Source

### Android (Flutter)
```bash
cd apps/mobile
flutter pub get
flutter test

# Direct (GitHub APK with optional self-update)
flutter build apk --flavor direct --release

# Google Play (no REQUEST_INSTALL_PACKAGES, Play Store update flow)
flutter build appbundle --flavor play --release
```

### macOS Menu Bar (Swift)
```bash
cd apps/macos-menubar
swift build -c release
swift test
./scripts/bundle.sh
```

---

## 📂 Repository Layout

```
Minar/
├── apps/
│   ├── mobile/             # Flutter Android app (Kotlin/Java widgets & receivers)
│   │   ├── android/        # direct & play flavors, AppWidgets, WorkManager, notifications
│   │   ├── lib/            # Flutter UI, controllers, API clients, and schedule cache
│   │   └── test/           # Dart unit and widget tests
│   └── macos-menubar/      # Native Swift macOS menu bar application & Swift tests
├── PRIVACY.md
└── README.md
```

---

## 📄 License

Open-source and available under the [MIT License](LICENSE).
