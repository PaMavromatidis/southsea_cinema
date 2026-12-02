# Southsea Cinema

Southsea Cinema is a Flutter application developed as a university Computer
Science coursework project. It lets users browse a small movie catalogue,
select tickets, and record bookings on an Android device.

## Project overview

The application demonstrates a mobile cinema-booking experience using local
movie data and on-device persistence. Its interface includes movie listings,
booking details, a basket, booking history, and customer settings.

## Features

### Movie listings and ticket booking

- Displays movie posters, titles, age ratings, synopses, and screening times.
- Shows ticket prices and booking details on each movie's details screen.
- Loads movie data from `assets/data/movies.json` and poster images from
  `assets/images/`.
- Provides a movie details screen where users can select up to five tickets
  and add them to the basket.

### Basket and service charges

- Allows users to change ticket quantities, remove items, and update the order.
- Displays the ticket subtotal, a flat £4 service charge for a non-empty
  basket, and the total due.
- Buying tickets records a booking and clears the basket. The application does
  not process payments.

### Booking history

- Uses SQLite database version 2 and a one-to-many relationship: each booking
  can have multiple `booking_items` rows linked by `booking_items.booking_id`
  to `bookings.id`.
- Automatically migrates version 1 databases to version 2 without changing
  existing bookings.
- Saves the booking and its items in one transaction. If an item insert fails,
  the transaction rolls back and the basket is not cleared.
- Stores movie IDs, titles, screening times, unit prices, and quantities as
  purchase-time snapshots. History displays item quantities, unit prices, and
  line totals.
- Continues to show the original summary for older bookings without item rows.
- Displays saved bookings in descending booking-number order.
- Adds three sample bookings when the database is first created.

### Customer settings and themes

- Saves the customer address, email address, patron number, and email-news
  preference using `SharedPreferencesAsync`.
- Provides light and dark themes. Dark mode is the default, and the selected
  theme is saved using `SharedPreferencesAsync`.
- Applies settings when users select **SAVE SETTINGS**. **CANCEL** reloads
  saved settings and discards unsaved changes.

## Platform support

The application is configured to run on Android devices and emulators. Other
platforms, including Flutter Web, are not supported by the application entry
point.

## Technologies and dependencies

- Flutter and Dart.
- Runtime packages: `material_ui`, `cupertino_icons`,
  `shared_preferences`, `sqflite`, and `path`.
- Development and test packages: `flutter_test`, `flutter_lints`,
  `shared_preferences_platform_interface`, and `sqflite_common_ffi`.

## Installation and launch

Install Flutter with the Android toolchain, configure an Android emulator or
connect an Android device, and clone this repository. From the project
directory, fetch the packages and launch the app:

```bash
flutter pub get
flutter devices
flutter run
```

Check that an Android device or emulator appears in the output of
`flutter devices` before launching the application.

## Testing and static analysis

Run the automated tests and static analysis from the project directory:

```bash
flutter test
dart analyze
```

## Project structure

```text
southsea_cinema/
├── android/                 # Android platform project
├── assets/
│   ├── data/                 # Movie catalogue data
│   └── images/               # Movie posters
├── lib/
│   ├── database/             # SQLite database access
│   ├── models/               # Movie, basket, booking, and preference models
│   ├── repositories/         # Movie and basket data access
│   ├── theme/                # Light and dark theme definitions
│   ├── views/                # Application screens
│   ├── widgets/              # Shared interface widgets
│   ├── constants.dart        # Shared application constants
│   └── main.dart             # Application entry point and routes
├── test/                     # Unit and widget tests
├── analysis_options.yaml     # Dart analysis configuration
├── pubspec.yaml              # Package dependencies and asset declarations
└── README.md
```
