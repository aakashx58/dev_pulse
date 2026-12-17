# Running and Publishing `dev_pulse`

This guide covers how to run the example app, run the test suite, and publish the package to [pub.dev](https://pub.dev).

## Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (includes the Dart SDK)
- Verify your setup:

```powershell
flutter doctor
```

> Earlier checks found the Dart SDK (3.14.3) but not the Flutter SDK on PATH. Install Flutter and restart your terminal before proceeding.

---

## Run the Example App

The example is a standalone Flutter application in `example/` that depends on `dev_pulse` via a relative path.

```powershell
# 1. Go into the example directory
cd example

# 2. Resolve dependencies (links dev_pulse at ../)
flutter pub get

# 3. Run on a connected device / emulator
flutter run

# 4. (Optional) Run on Chrome web
flutter run -d chrome
```

The example demonstrates the floating debug bubble, log viewer, error dashboard, and export features.

---

## Run the Test Suite

From the package root:

```powershell
# Install dependencies
dart pub get

# Run all unit and widget tests
dart test

# Analyze the code (static analysis)
dart analyze lib test
```

Expected result: zero errors. Any reported issues should be pre-existing Flutter deprecation infos, not failures caused by the package rename.

---

## Publish to pub.dev

Before publishing, make sure you are logged in to pub.dev:

```powershell
dart pub login
```

### 1. Dry run (recommended)

Validate the package without actually publishing:

```powershell
dart pub publish --dry-run
```

This checks `pubspec.yaml`, file inclusion/exclusion (`.pubignore`), and dependency resolution.

### 2. Publish

```powershell
dart pub publish
```

You will be prompted to confirm. Once published, the package is available at:

```
https://pub.dev/packages/dev_pulse
```

### 3. Versioning

The current version in `pubspec.yaml` is `1.0.0`. Follow [semantic versioning](https://semver.org/) for future releases:

- Patch (`1.0.1`): backward-compatible bug fixes
- Minor (`1.1.0`): new backward-compatible features
- Major (`2.0.0`): breaking changes

After changing the version, run `dart pub publish` again.

---

## Consumer Usage

Add `dev_pulse` to your `pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  dev_pulse: ^1.0.0
```

Then run:

```powershell
flutter pub add dev_pulse
```

Import and initialize in your `main()`:

```dart
import 'package:dev_pulse/dev_pulse.dart';
import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  DebugLog.init(
    const DebugBubbleConfig(
      captureUncaughtErrors: true,
      consoleOutput: true,
    ),
  );

  runApp(const MyApp());
}
```

---

## File Overview

| Path | Purpose |
|------|---------|
| `pubspec.yaml` | Package manifest (name, version, dependencies) |
| `lib/dev_pulse.dart` | Public barrel export |
| `lib/src/` | Internal implementation |
| `example/` | Demo Flutter application |
| `test/` | Unit and widget tests |
| `.pubignore` | Files excluded from pub.dev publishing |
