<p align="center">
  <img src="assets/taricordi.png" alt="Taricordi Icon" width="110" />
</p>

<h1 align="center">Taricordi</h1>

<p align="center">
  <strong>Taricordi</strong> = <em>"T'aricordi?"</em> (<em>"Do you remember?"</em>)
</p>

<p align="center">
  A lightweight, offline-first Android medication reminder built with Flutter.
</p>

---

## What It Does

- **Flexible Scheduling**: Daily, every X days, specific weekdays, or monthly schedules with multiple daily dose times and custom units.
- **Optional Recipients ("For Whom")**: Assign medicines to a person or pet right from the editor—reusing existing entries or adding new ones on the fly—and see the recipient across reminder notifications, the medicine list, today's schedule, and lockscreen popups.
- **Reliable Android Alarms**: Exact alarms with optional full-screen lockscreen popups or standard notifications, plus automatic re-remind if dismissed until confirmed or skipped.
- **Stock Tracking**: Automatically decrements remaining stock on dose confirmation, flags low stock, and estimates days remaining.
- **JSON Import & Export**: Export your medication list and schedules to a simple, human-readable `.json` file (no format lock-in) and import/merge it anytime from Settings.
- **Clean Interface**: Light and Dark themes with English and Italian localization.
- **100% Local & Private**: All data stays on-device in SQLite (Drift) with no accounts or cloud tracking.

## Screenshots

### Light Mode
<p align="center">
  <img src="assets/screenshot_01.png" alt="Today - Light" width="240" />
  <img src="assets/screenshot_02.png" alt="Medicines - Light" width="240" />
  <img src="assets/screenshot_03.png" alt="Settings - Light" width="240" />
</p>

### Dark Mode
<p align="center">
  <img src="assets/screenshot_04.png" alt="Today - Dark" width="240" />
  <img src="assets/screenshot_05.png" alt="Medicines - Dark" width="240" />
</p>

## Development

```bash
# Run analyzer & tests (via Docker)
docker compose run --rm flutter sh -c "flutter analyze && flutter test tests/"

# Build signed release bundle (requires android/key.properties & keystore)
docker compose run --rm flutter flutter build appbundle --release
```
