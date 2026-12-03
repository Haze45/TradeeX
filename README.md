# TradeX — Flutter Trading App

TradeX is a simulated stock trading application built with Flutter. It provides a market dashboard, live mock stock prices, multiple watchlists, simulated buy and sell orders, portfolio holdings, and order history.

> **Disclaimer:** TradeX is a demonstration application. It uses locally generated simulated market prices and local portfolio data. It does not connect to a broker, execute real trades, or provide real-time exchange prices.

## Features

- **Live Market:** View simulated stock prices, last traded price (LTP), absolute price changes, and percentage changes.
- **Dashboard:** Access Market, Watchlists, Holdings, and Order History through selectable filter chips.
- **Watchlists:** Create and manage multiple watchlists, add or remove stocks, reorder stocks, and open prefilled trade tickets.
- **Buy and Sell:** Place simulated market orders with quantity, wallet balance, and holdings validation.
- **Holdings:** Track share quantities, average cost, current market value, and profit or loss with live mock price updates.
- **Order History:** Review previously executed simulated buy and sell orders.
- **Local Persistence:** Store watchlists and portfolio information on the device.
- **Responsive UI:** Adapt the interface to different mobile screen sizes.

## Supported Stocks

TradeX currently supports these 10 stocks:

| Symbol     | Company                   |
|------------|---------------------------|
| RELIANCE   | Reliance Industries       |
| TCS        | Tata Consultancy Services |
| INFY       | Infosys                   |
| HDFCBANK   | HDFC Bank                 |
| ICICIBANK  | ICICI Bank                |
| SBIN       | State Bank of India       |
| ITC        | ITC                       |
| LT         | Larsen & Toubro           |
| BHARTIARTL | Bharti Airtel             |
| AXISBANK   | Axis Bank                 |

## Technology Stack

- Flutter and Dart
- Material 3
- Riverpod 3 for state management
- GoRouter for navigation
- Hive CE for local persistence
- Dart Streams for market price updates
- Equatable for value equality
- UUID for unique identifiers
- Intl for formatting

## Project Architecture

The project follows a feature-first structure with separation of domain, data, and presentation responsibilities.

```text
lib/
├── app/
│   └── router.dart
├── core/
│   ├── constants/
│   ├── database/
│   ├── di/
│   ├── errors/
│   ├── theme/
│   └── utils/
└── features/
    ├── dashboard/
    ├── holdings/
    ├── market/
    ├── trading/
    └── watchlist/
```

### Design Principles

- Use a shared mock market feed for stock prices.
- Publish market price updates through Dart Streams.
- Store monetary values as integer paise to avoid floating-point money calculations.
- Persist portfolio and watchlist data locally.
- Keep business rules in domain entities and use cases rather than UI widgets.

## Requirements

Install the following:

- Flutter SDK compatible with the Dart SDK constraint in `pubspec.yaml`.
- Dart SDK included with Flutter.
- Android Studio or Visual Studio Code.
- Android emulator or physical Android device.
- macOS and Xcode for building and running the iOS application.

## Setup

Clone the repository:

```bash
git clone <YOUR_GITHUB_REPOSITORY_URL>
cd trade_x
```

Check your Flutter installation:

```bash
flutter doctor
```

Install dependencies:

```bash
flutter pub get
```

## Run the Application

Start the application on a connected device or emulator:

```bash
flutter run
```

List available devices:

```bash
flutter devices
```

## Build

Build a release Android APK:

```bash
flutter build apk --release
```

Build an Android App Bundle:

```bash
flutter build appbundle --release
```

Build an iOS release IPA (requires macOS and Xcode):

```bash
flutter build ipa --release
```

## Testing and Code Analysis

Run all tests:

```bash
flutter test
```

Run static analysis:

```bash
flutter analyze
```

Format Dart files:

```bash
dart format lib test
```

## Project Status

TradeX is a learning and demonstration project for simulated stock trading.

All market prices and transactions are simulated. The application is not connected to a real stock exchange or brokerage service. It should not be used for actual investment decisions.

## License

Add your chosen open-source license before publicly distributing this project.
