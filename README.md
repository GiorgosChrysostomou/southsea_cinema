# Southsea Cinema - Flutter Coursework

This repository contains coursework for the **Programming Applications and Programming Languages (M30235)** and **User Experience Design and Implementation (M32605)** modules at the University of Portsmouth.

The app is a Flutter implementation of the [Southsea Cinema website](https://southseacinema.savoysystems.co.uk/SouthseaCinema.dll/). It lets customers browse screenings, choose tickets, manage a basket, save bookings locally, and sync their profile and appearance settings to Firestore.

## Features

- Browse films and screening details loaded from the Cloud Firestore `movies` collection, with poster images from `assets/images/`.
- Open a film listing, choose up to five tickets, and add them to the basket.
- Review ticket quantities and totals, remove tickets, or clear the basket.
- Check out to save a numbered booking (for example, `SC-0004`) and its film, quantity, and unit-price rows in a local SQLite database.
- View past bookings. A new database is initialized with three sample bookings.
- Save a customer profile and email-news preference in the signed-in user's Firestore document.
- Switch between light and dark themes. The selected theme is saved with the signed-in user's Firestore settings; signed-out users and new profiles default to dark mode.
- Create an account or log in with Firebase email/password or Google authentication, and view or sign out of the account from the navigation drawer.

## Platform

The app uses `sqflite`, which supports Android, iOS, and macOS. Windows and Linux require additional SQLite FFI setup, and web requires a separate web database adapter; neither is configured for running this app. The database tests use `sqflite_common_ffi`.

## Getting started

### Prerequisites

- [Flutter](https://docs.flutter.dev/get-started/install) with the toolchain for your target platform.
- An Android or iOS emulator/device, or a Mac for macOS desktop.
- Git.

### Clone

```bash
git clone https://github.com/GiorgosChrysostomou/southsea_cinema.git
cd southsea_cinema
```

### Install dependencies

```bash
flutter pub get
```

### Run

Start a supported device, emulator, or macOS target, then run:

```bash
flutter run
```

### Seed the Firestore movie catalogue

The one-time seed utility uploads the two current films to the `movies` collection. From the project root, run it in Chrome:

```bash
flutter run -t tool/seed_movies.dart -d chrome
```

Wait for the page to report that the films were uploaded, then press `q` in the terminal to stop the utility. Run the app normally afterward. The Firebase web options are configured in `lib/firebase_options.dart`; Firestore must be enabled and its rules must permit the write. Do not leave public write access enabled.

## Tests

Run the automated unit, widget, and integration tests with:

```bash
flutter test
```

Run static analysis with:

```bash
dart analyze
```

## Project structure

```text
southsea_cinema/
├── assets/
│   └── images/                   # Film poster images
├── lib/
│   ├── constants.dart            # App title and theme colours
│   ├── main.dart                 # Firebase initialization, app themes, and routes
│   ├── database/
│   │   └── cinema_db.dart        # SQLite bookings, items, and migrations
│   ├── models/
│   │   ├── booking.dart          # Booking data model
│   │   ├── booking_item.dart     # Per-film booking item data model
│   │   ├── customer_settings.dart # Customer profile and appearance settings
│   │   └── movie.dart            # Movie data model
│   ├── repositories/
│   │   ├── auth_repository.dart   # Firebase email/password and Google authentication
│   │   ├── basket_repository.dart # In-memory ticket basket
│   │   ├── movie_repository.dart  # Cloud Firestore movie loading
│   │   └── settings_repository.dart # Cloud Firestore user settings
│   ├── views/
│   │   ├── auth_view.dart        # Email/password login and account creation
│   │   ├── basket_view.dart      # Basket, checkout, and past bookings
│   │   ├── home_view.dart        # Film list
│   │   ├── movie_listing.dart    # Film details and ticket selection
│   │   └── settings_view.dart    # Customer profile and appearance settings
│   └── widgets/
│       ├── movie_card.dart       # Film card used in the film list
│       ├── nav_drawer.dart       # Navigation and Firebase account actions
│       └── primary_button.dart   # Reusable primary button
├── test/
│   ├── database/                # SQLite database tests
│   ├── helpers/                 # Test fakes
│   ├── integration/             # Booking-flow tests
│   ├── models/                  # Model tests
│   ├── repositories/            # Repository tests
│   ├── views/                   # Screen/widget tests
│   ├── widgets/                 # Reusable widget tests
│   └── main_test.dart           # Theme selection and persistence tests
├── tool/
│   └── seed_movies.dart         # One-time Firestore catalogue uploader
└── pubspec.yaml                 # Dependencies, assets, and project settings
```

## Packages

### App dependencies

- `cupertino_icons`: Cupertino-style icons.
- `firebase_core`: initializes Firebase for the app.
- `firebase_auth`: email/password authentication and account-state updates.
- `cloud_firestore`: loads the movie catalogue from Cloud Firestore.
- `sqflite`: local SQLite database for bookings.
- `path`: database file path construction.

### Development dependencies

- `firebase_auth_mocks`: mock Firebase Authentication in tests.
- `fake_cloud_firestore`: in-memory Firestore for repository and widget tests.
- `flutter_test`: Flutter unit and widget testing.
- `flutter_lints`: Dart and Flutter lint rules.
- `mock_exceptions`: configure expected Firebase errors in tests.
- `sqflite_common_ffi`: FFI-backed SQLite database for tests.
