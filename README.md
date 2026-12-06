# Investments App

An Android mobile app (Flutter) for viewing, editing and analyzing investments.
It works with the REST API from the `investments-server` repository.

## Features

- Investment list with a running total and pull-to-refresh
- Add, edit (tap a record) and delete (swipe left with confirmation)
- Search by investor name or company name
- Sorting by ID, investor, company, amount and date (ascending or descending)
- Filters by amount range and by date range
- Analytics screen (Аналитика): total, average, median, minimum and maximum, standard deviation, quartiles, outliers, shares by company and investor, short written conclusions
- Charts screen (Динамика): investments by year and by month, cumulative total, year-over-year change
- Analytics and charts are built from the current selection (after search and filters)

The app interface is in Russian.

## Tech stack

Flutter (Material 3), `http`, `fl_chart`.

## Project structure

```
lib/
  main.dart
  config.dart            # server address and key (created manually, not committed)
  config.example.dart    # template for config.dart
  models/
    investment.dart      # record model
  services/
    api_service.dart     # all HTTP requests to the server
  screens/
    investments_list_screen.dart   # list, search, sorting, filters
    investment_form_screen.dart    # create and edit
    analytics_screen.dart          # analytics
    charts_screen.dart             # charts
  utils/
    stats.dart           # statistics and formatting
    time_series.dart     # grouping by year and month
```

## Installation

1. Install [Flutter](https://docs.flutter.dev/get-started/install) and Android Studio (Android SDK).
2. Set up and start the server from the `investments-server` repository.
3. Install dependencies:
   ```bash
   flutter pub get
   ```
4. Create `lib/config.dart` based on `lib/config.example.dart`:
   ```dart
   class Config {
     static const String baseUrl = 'https://your-address.ngrok-free.dev';
     static const String apiKey = 'the_value_of_API_KEY_from_the_server';
   }
   ```
5. Connect a phone over USB with debugging enabled (or start an emulator) and run:
   ```bash
   flutter run
   ```

`config.dart` must not be committed (it is listed in `.gitignore`).

## Building an APK for other phones

Make sure `android/app/src/main/AndroidManifest.xml` contains this line before the `<application` tag:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

Build:

```bash
flutter build apk --release
```

The resulting file: `build/app/outputs/flutter-apk/app-release.apk`.
The key from `config.dart` is embedded in the APK, so only share the app with people you trust.

## Working with ngrok

On the free plan the address may change after ngrok is restarted. When that happens, update `baseUrl` in `config.dart` and do a full restart of the app (not a hot reload, because the values are declared as `const`). Requests include the `ngrok-skip-browser-warning` header, otherwise ngrok returns an HTML page instead of JSON.

## Troubleshooting

| Symptom | Cause |
|---------|-------|
| "Неверный или отсутствует ключ доступа" (invalid or missing access key) | `apiKey` in `config.dart` does not match `API_KEY` on the server |
| Connection error or timeout | The server or ngrok is not running, or the address has changed |
| `INSTALL_FAILED_USER_RESTRICTED` on Xiaomi/POCO | Enable "Install via USB" in developer options and keep the screen unlocked |
| Build fails with `UnknownHostException` | DNS or network problem on the computer |

## Ideas for further development

- Choosing a company from a reference list when adding a record
- User authentication
- Data export (CSV, PDF)
- Permanent hosting instead of ngrok
