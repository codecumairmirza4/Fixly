# Fixly

Every Repair. One Place.

A Flutter marketplace for home and everyday services on Android and iOS. Customers request a service, compare quotations and confirm one technician.

## Setup

Firebase configuration is not included. Connect your own Firebase project before building:

```sh
flutter pub get
npm --prefix functions install
flutterfire configure
```

This creates `lib/firebase_options.dart`, `android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist`.

## Run with local test data

Requires the Firebase CLI and Java.

```sh
tool/emulators.sh
flutter run --dart-define=FIXLY_EMULATOR=true
```

## Test

```sh
flutter analyze
flutter test
```
