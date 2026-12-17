# Changelog

All notable changes to `dev_pulse` will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-13

### Added

- **Floating debug bubble** — draggable, tappable in-app bubble that expands into a full-featured diagnostic dashboard.
- **In-app log viewer** — scrollable log list with search, filter, and entry detail views.
- **Error dashboard** — centralized view of captured errors, stack traces, and unhandled exceptions.
- **Uncaught error capture** — automatically catches and reports uncaught Dart/Flutter errors.
- **Console sink** — redirects `print()` and `debugPrint()` output into the in-app log stream.
- **Log export** — export logs to plain text or JSON with configurable entry limits and older-entry dropping.
- **Debug configuration** — `DebugBubbleConfig` for capture flags, console output, and buffer capacity.
- **Theme support** — `DebugBubbleTheme` with severity-based color palette for logs and errors.
- **Build mode awareness** — debug/release/profile build detection for conditional logging behavior.
- **Public API surface** — `DebugBubble`, `DebugBubbleConfig`, `DebugBubbleController`, `DebugBubbleTheme`, `DebugLog`, `DebugLogLevel`, `DebugLogEntry`, `DebugLogFilter`, `DebugErrorInfo`, `DebugRedactionConfig`.
- **Widget & unit test suite** — comprehensive tests covering UI widgets, config validation, export, sanitization, and controller lifecycle.
- **Example application** — standalone Flutter demo app showcasing the floating bubble, dashboard, and export features.

### Changed

- Initial public release of `dev_pulse`.

### Fixed

- N/A (initial release)

### Deprecated

- N/A (initial release)

### Removed

- N/A (initial release)

### Security

- Sensitive-field redaction (`password`, `passwd`, `secret`, `token`, `authorization`, `cookie`, `apikey`, `privatekey`, `accesskey`, `credential`) in logged payloads.
