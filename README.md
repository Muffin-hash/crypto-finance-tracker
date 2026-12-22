### `README.md`

```markdown
# Live Crypto Tracker (Flutter + BLoC)

A dark-themed Flutter cryptocurrency market tracker powered by the CoinGecko API, `flutter_bloc`, `equatable`, `http`, and `connectivity_plus`. It fetches the top 20 coins by market cap, displays 24-hour price changes, supports pull-to-refresh, and handles offline/API failure states cleanly.

## Features

- **Live Market Data:** Fetches the top 20 cryptocurrencies (USD) from CoinGecko (`coins/markets`).
- **BLoC State Management:** Separates UI rendering from async fetching and error handling using `CryptoBloc`, `CoinEvent`, and `CoinState`.
- **Connectivity Awareness:** Checks network status via `ConnectivityService` before calling the API and shows a dedicated offline screen when disconnected.
- **Pull-to-Refresh & Retry:** Supports `RefreshIndicator` (even on error screens) plus a manual **Retry** button.
- **Dark Finance UI:** Uses a dark slate/indigo palette with green/red 24h indicators and fallback coin icons when images fail to load.

## Tech Stack

- **Framework:** Flutter (Dart)
- **State Management:** `flutter_bloc`, `equatable`
- **Networking:** `http`
- **Connectivity:** `connectivity_plus`
- **Data Source:** CoinGecko Public Market API

## Project Structure

```text
lib/
  main.dart   # App entry, Coin model, ApiService, ConnectivityService, CryptoBloc, and CryptoScreen

```

## Getting Started

1. Add the dependencies to `pubspec.yaml`:
```yaml
dependencies:
  flutter:
    sdk: flutter
  http: ^1.2.0
  flutter_bloc: ^8.1.0
  equatable: ^2.0.5
  connectivity_plus: ^6.0.0

```


2. Install packages and run the app:
```bash
flutter pub get
flutter run

```



## Notes & Future Improvements

* CoinGecko's public endpoint can rate-limit frequent refreshes; consider adding request throttling/debouncing or local caching.
* Add request timeouts (`Duration`) on `http.get` so slow networks fail predictably.
* Consider splitting models, services, BLoC, and UI into separate files as the app grows.

```

### Brief GitHub Description

Dark-themed Flutter crypto market tracker using BLoC, CoinGecko API, connectivity checks, pull-to-refresh, and offline error handling.

```

