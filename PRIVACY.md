# Privacy Policy for Minar

*Last updated: December 26, 2026*

Minar ("we", "our", or "the app") is an independent, ad-free prayer times application with no accounts, analytics, or tracking SDKs.

## Information Stored on Your Device
- **App Preferences:** Language, calculation method, notification settings, pinned notification options, and widget preferences are stored locally in device preferences.
- **Cached Prayer Schedules:** Up to 31 days of fetched prayer timetables are cached locally so the app, notifications, and widgets keep working offline.
- **No Account Required:** Minar does not require registration, login, or personal profile information.

## Optional Location Data
- **Network IP Mode (Default, zero permissions):** Requests your approximate city/region from IP geolocation services without requesting device location permission.
- **Coarse Device Location Mode (Android, optional):** Requests `ACCESS_COARSE_LOCATION` only (Wi-Fi/cell, no GPS hardware). Coordinates are rounded to 3 decimal places (~100 m) before reverse geocoding or prayer-time requests. Location data is not stored on Minar servers or sold to third parties.
- **Manual City Selection:** No device location permission is used.

## Third-Party Network Endpoints
Depending on the features you use, Minar makes direct HTTPS requests (no Minar backend, no personal identifiers) to:
- **free.freeipapi.com** (`https://free.freeipapi.com/api/v1/json`) — primary IP-based approximate location lookup when auto-location IP mode is enabled.
- **ipwho.is** (`https://ipwho.is/`) — fallback IP-based approximate location lookup when the primary provider fails.
- **api.bigdatacloud.net** (`https://api.bigdatacloud.net/data/reverse-geocode-client`) — ephemeral reverse geocoding for coarse device location (coordinates rounded to 3 decimal places).
- **geocoding-api.open-meteo.com** (`https://geocoding-api.open-meteo.com/v1/search`) — city search and autocomplete when selecting a location manually.
- **ezanvakti.imsakiyem.com** (`https://ezanvakti.imsakiyem.com/api/...`) — Diyanet prayer time schedules and district search (default method).
- **api.aladhan.com** (`https://api.aladhan.com/v1/...`) — AlAdhan prayer time schedules (coordinate requests rounded to 3 decimal places).
- **api.github.com / github.com** (`https://api.github.com/repos/liondepierre/Minar/releases/latest`) — optional update check when checking for updates on direct (non-Play Store) builds.

Fonts use local system font stacks with zero runtime font downloads.

## Notifications & Alarms
If enabled, Minar schedules local notifications and alarms on your device for daily prayer times and optional reminders. Exact alarms fall back to inexact alarms if exact alarm permission is denied.

## Children's Privacy
Minar does not knowingly collect personal information from children.

## Contact
If you have any questions about this Privacy Policy, contact:
- Email: mertaslantas@outlook.com
- Repository: https://github.com/liondepierre/Minar
