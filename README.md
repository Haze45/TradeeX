# TradePro — Flutter Trading App

A simulated stock trading application built with Flutter. It provides live mock market prices,
watchlists, buy/sell orders, portfolio holdings, and order history.

> This application uses simulated market prices and local portfolio data. It does not connect to a
> broker or execute real trades.

## Features

- **Live market:** Mock price updates for the supported stocks, including LTP, absolute change, and
  percentage change.
- **Watchlists:** Create and manage multiple watchlists, add or remove stocks, reorder entries, and
  open a prefilled trade ticket.
- **Buy and sell:** Place simulated market orders with quantity, balance, and holdings validation.
- **Holdings:** View quantities, average cost, current value, and profit/loss with live price
  updates.
- **Order history:** Review completed simulated orders.
- **Local persistence:** Store watchlists and portfolio data on the device.

## Supported stocks

The application uses these 10 stocks:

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

## Technology

- Flutter and Dart
- Material 3
- Riverpod for state management
- GoRouter for navigation
- Hive CE for local persistence
- Dart Streams for market price updates
- Equatable for value equality
- UUID for unique identifiers
- Intl for formatting

## Architecture

The codebase is organized by feature. Each feature separates its domain, data, and presentation
responsibilities.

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

### Design principles

- Keep market prices in a shared mock market feed.
- Use streams to publish price changes to interested screens.
- Store monetary values as integer paise to avoid floating-point money calculations.
- Persist portfolio and watchlist data locally.
- Keep business rules in domain entities and use cases rather than UI widgets.

## Requirements

Install:

- Flutter SDK compatible with the Dart SDK constraint in `pubspec.yaml`
- Dart SDK included with Flutter
- An IDE such as Android Studio or Visual Studio Code
- An Android emulator, iOS simulator, or supported physical device

### Windows development

For Windows builds or tests that compile native dependencies, install Visual Studio 2022 or Visual
Studio Build Tools with the **Desktop development with C++** workload, including an MSVC toolchain
and Windows SDK.

## Setup

Clone or open the project, then run:

```bash
flutter doctor
flutter pub get
```

## Run the application

```bash
flutter run
```

To list available devices:

```bash
flutter devices
```

## Run tests

Run the complete test suite:

```bash
flutter test
```

Run a specific test file:

```bash
flutter test test/features/market/data/mock_market_feed_test.dart
```

Run static analysis:

```bash
flutter analyze
```

## Project status

This is a learning and demonstration project for simulated trading. Market prices are generated
locally and should not be treated as real-time exchange prices or investment information.
