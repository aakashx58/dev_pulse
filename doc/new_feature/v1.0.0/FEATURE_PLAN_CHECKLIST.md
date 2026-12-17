# dev_pulse â€” Feature Implementation Check Sheet

> **Constraints:** 0 runtime dependencies (`pubspec.yaml` stays `flutter: sdk: flutter` only), O(1) unread counter updates, and 0% overhead in release mode (`BuildMode.isRelease`).

---

## Phase 1: Core Store & Controller (Unread Tracking + Granular Clear + Single Delete)

- [x] **1.1 Update `DebugLogStore` (`lib/src/core/debug_log_store.dart`)**
  - [x] Add `removeById(int id)` returning `DebugLogEntry?` (adjusts `_errorCount` if removed entry was an error, invalidates `_cachedSnapshot`).
  - [x] Add `clearErrors()` to remove only entries where `level.isError == true` (resets `_errorCount = 0`, keeps non-error logs).
  - [x] Add `clearNonErrors()` / `clearLogsOnly()` to remove only entries where `level.isError == false` (keeps errors and `_errorCount` intact).
  - [x] Expose eviction notification or return evicted entry from `add()` so `DebugBubbleController` can adjust `_unreadErrorCount` in O(1).
- [x] **1.2 Update `DebugBubbleController` (`lib/src/core/dev_pulse_controller.dart`)**
  - [x] Track `_lastAcknowledgedErrorId` (`int`), `_individuallyReadErrorIds` (`Set<int>`), and cached `_unreadErrorCount` (`int`).
  - [x] Expose `int get unreadErrorCount` and `bool isEntryRead(DebugLogEntry entry)`.
  - [x] Add `markErrorAsRead(int entryId)` â€” idempotent; decrements `_unreadErrorCount` by 1 if the entry is an unread error.
  - [x] Add `markAllErrorsAsRead()` â€” sets `_lastAcknowledgedErrorId` to latest entry ID, clears `_individuallyReadErrorIds`, sets `_unreadErrorCount = 0`.
  - [x] Add `removeEntry(int id)` â€” removes single entry from store and updates `_unreadErrorCount` if it was an unread error.
  - [x] Add `clearErrors()` and `clearLogsOnly()` â€” updates store and syncs `_unreadErrorCount` & `_individuallyReadErrorIds`.
- [x] **1.3 Phase 1 Unit Tests**
  - [x] Test store `removeById`, `clearErrors`, `clearLogsOnly`, and `_errorCount` consistency.
  - [x] Test controller `unreadErrorCount` on: new error, `markErrorAsRead` (single & duplicate calls), `markAllErrorsAsRead`, ring-buffer eviction, `removeEntry`, `clearErrors`, `clearLogsOnly`, and `clear`.

---

## Phase 2: Config & Public Models (Double-Tap + Custom Dashboard Tab)

- [x] **2.1 Add `BubbleDoubleTapAction` & `DebugCustomTab`**
  - [x] Create `BubbleDoubleTapAction` enum: `none`, `showClearMenu`, `clearAll`, `clearErrors`, `clearLogsOnly`, `markAllErrorsRead`, `custom`.
  - [x] Create `DebugCustomTab` class (`title`, optional `icon`, `WidgetBuilder builder`).
- [x] **2.2 Update `DebugBubbleConfig` (`lib/src/core/dev_pulse_config.dart`)**
  - [x] Add `doubleTapAction` (default `BubbleDoubleTapAction.none` so single-tap has no 300ms delay unless opted in).
  - [x] Add `VoidCallback? onBubbleDoubleTap` (used when `doubleTapAction == BubbleDoubleTapAction.custom`).
  - [x] Add `bool autoMarkErrorsReadOnErrorsTab = false` (opt-in auto-clear on Errors tab open).
  - [x] Add `List<DebugCustomTab> customTabs = const []`.
  - [x] Update `copyWith(...)` (including `clearOnBubbleDoubleTap` flag).
- [x] **2.3 Export Public Symbols (`lib/dev_pulse.dart`)**
  - [x] Export `BubbleDoubleTapAction` and `DebugCustomTab`.
- [x] **2.4 Phase 2 Unit Tests**
  - [x] Update `config_validation_test.dart`, `copy_with_test.dart`, and `api_surface_test.dart`.

---

## Phase 3: Floating Bubble UI (Unread Badge + Double-Tap Clear Options)

- [x] **3.1 Update `FloatingBubble` (`lib/src/ui/bubble.dart`)**
  - [x] Switch badge count from `controller.errorCount` to `controller.unreadErrorCount` (and update `Semantics` label).
  - [x] Attach `onDoubleTap` on `GestureDetector` **only** when `config.doubleTapAction != BubbleDoubleTapAction.none`.
  - [x] Handle direct double-tap actions (`clearAll`, `clearErrors`, `clearLogsOnly`, `markAllErrorsRead`, `custom`).
  - [x] Implement compact overlay/popup menu for `BubbleDoubleTapAction.showClearMenu` near the bubble (without using host `Navigator`), offering:
    - Clear All Logs
    - Clear Errors Only
    - Clear Logs Only
    - Mark Errors Read (Clear Badge)

---

## Phase 4: Dashboard & Log List UI (Per-Error Read, Tab Reset, Single Delete & Custom Tabs)

- [x] **4.1 Update `DashboardOverlay` (`lib/src/ui/dashboard.dart` & `lib/src/ui/actions.dart`)**
  - [x] Auto-call `controller.markAllErrorsAsRead()` when switching to the `Errors` tab (`index == 1`) only when `config.autoMarkErrorsReadOnErrorsTab == true` (default `false`).
  - [x] Show unread count indicator on the `Errors` tab when `unreadErrorCount > 0`.
  - [x] Upgrade Clear action to support multi-option clear menu (`Clear All`, `Clear Errors Only`, `Clear Logs Only`, `Mark All Read`).
  - [x] Update `TabController` length to `3 + customTabs.length`, render custom tabs in `TabBar` & `TabBarView`, and enable `isScrollable: true` when `customTabs.isNotEmpty`.
- [x] **4.2 Update `LogListView` (`lib/src/ui/log_list.dart`) & `EntryDetailView` (`lib/src/ui/entry_detail.dart`)**
  - [x] On `Logs` and `Errors` tabs, call `controller.markErrorAsRead(entry.id)` when an error entry is expanded or opened in full detail.
  - [x] Show a subtle unread indicator (e.g. small dot) on unread error rows that disappears once opened.
  - [x] Add **single log delete**:
    - Delete icon button on expanded log items in `LogListView` (right-aligned `Wrap`).
    - Delete button in `EntryDetailView` (returns to list after deleting).

---

## Phase 5: Verification & Quality Check

- [x] **5.1 Widget Tests (`test/widget/`)**
  - [x] Test normal tab: opening an error decrements `unreadErrorCount` by 1; opening the same error again does not double-decrement.
  - [x] Test `Errors` tab open: preserves `unreadErrorCount` by default and resets to 0 when `autoMarkErrorsReadOnErrorsTab: true`.
  - [x] Test single log delete from list and detail view.
  - [x] Test bubble double-tap actions and `showClearMenu`.
  - [x] Test custom dashboard tab rendering.
- [x] **5.2 Final Checks**
  - [x] Verify `pubspec.yaml` still has 0 runtime dependencies.
  - [x] Run `flutter analyze` and `flutter test` â€” all passing.





