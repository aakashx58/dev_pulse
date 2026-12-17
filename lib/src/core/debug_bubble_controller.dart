import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../collectors/error_hook_registry.dart';
import '../export/json_exporter.dart';
import '../export/text_exporter.dart';
import '../utils/build_mode.dart';
import 'debug_bubble_config.dart';
import 'debug_log_entry.dart';
import 'debug_log_filter.dart';
import 'debug_log_level.dart';
import 'debug_log_service.dart';
import 'debug_log_store.dart';

/// State and log store manager for the debug bubble toolkit.
class DebugBubbleController extends ChangeNotifier {
  /// Creates a standalone or default controller with the given [config].
  DebugBubbleController({this.config = const DebugBubbleConfig()}) {
    _store = DebugLogStore(
      maxEntries: config.maxEntries,
      onEvicted: _onEntryEvicted,
    );
    _service = DebugLogService(
      config: config,
      store: _store,
      isActiveGetter: () => isActive,
      onEntryIngested: _onEntryIngested,
    );
    if (isActive && config.captureUncaughtErrors) {
      ErrorHookRegistry.instance.registerSink(this);
    }
  }

  bool _notificationScheduled = false;

  void _scheduleNotification() {
    if (_isDisposed || !isActive) return;
    if (_notificationScheduled) return;

    try {
      final binding = WidgetsBinding.instance;
      final phase = binding.schedulerPhase;
      final hasMountedWidgets = binding.rootElement != null;
      final inFrame =
          phase == SchedulerPhase.persistentCallbacks ||
          phase == SchedulerPhase.midFrameMicrotasks ||
          hasMountedWidgets;

      if (inFrame) {
        _notificationScheduled = true;
        binding.addPostFrameCallback((_) {
          _notificationScheduled = false;
          if (!_isDisposed && isActive) {
            notifyListeners();
          }
        });
        binding.scheduleFrame();
        return;
      }
    } catch (_) {
      // In isolated environments without a scheduler binding, fall through
    }

    notifyListeners();
  }

  /// The immutable configuration used by this controller.
  final DebugBubbleConfig config;

  late final DebugLogStore _store;
  late final DebugLogService _service;

  int _lastAcknowledgedErrorId = 0;
  int _latestIngestedId = 0;
  int _unreadErrorCount = 0;
  final Set<int> _individuallyReadErrorIds = <int>{};

  void _onEntryIngested(DebugLogEntry entry) {
    _latestIngestedId = entry.id;
    if (entry.level.isError && entry.id > _lastAcknowledgedErrorId) {
      _unreadErrorCount++;
    }
    _scheduleNotification();
  }

  void _onEntryEvicted(DebugLogEntry evicted) {
    _decrementUnreadIfNeeded(evicted);
  }

  void _decrementUnreadIfNeeded(DebugLogEntry entry) {
    if (!entry.level.isError) return;
    final wasUnread =
        entry.id > _lastAcknowledgedErrorId &&
        !_individuallyReadErrorIds.remove(entry.id);
    if (wasUnread && _unreadErrorCount > 0) {
      _unreadErrorCount--;
    }
  }

  /// Whether this controller is currently active (enabled, non-release mode, and not disposed).
  bool get isActive => !isDisposed && config.enabled && !BuildMode.isRelease;

  /// Whether this controller has been disposed.
  bool get isDisposed => _isDisposed;

  /// Unmodifiable view of currently stored log entries, oldest to newest.
  List<DebugLogEntry> get entries => _store.snapshot();

  /// Total number of entries currently stored in the buffer.
  int get entryCount => _store.length;

  /// Number of entries evicted due to ring buffer capacity since creation or last clear.
  int get droppedCount => _store.droppedCount;

  /// Number of stored entries that represent an error level.
  int get errorCount => _store.errorCount;

  /// Number of unread error-level entries currently stored.
  int get unreadErrorCount => _unreadErrorCount;

  /// Returns `true` if [entry] is non-error or has already been marked read.
  bool isEntryRead(DebugLogEntry entry) {
    if (!entry.level.isError) return true;
    return entry.id <= _lastAcknowledgedErrorId ||
        _individuallyReadErrorIds.contains(entry.id);
  }

  /// Whether the dashboard overlay is currently visible.
  bool get isDashboardOpen => _isDashboardOpen;

  bool _isDisposed = false;
  bool _isDashboardOpen = false;

  /// Ingests a new log event into the pipeline.
  void log(
    DebugLogLevel level,
    String message, {
    String? tag,
    String? subTag,
    Object? error,
    StackTrace? stackTrace,
    Map<String, Object?>? metadata,
    Object? json,
  }) {
    if (!isActive) return;
    _service.log(
      level,
      message,
      tag: tag,
      subTag: subTag,
      error: error,
      stackTrace: stackTrace,
      metadata: metadata,
      json: json,
    );
  }

  /// Returns entries matching the given [filter].
  List<DebugLogEntry> query(DebugLogFilter filter) {
    if (!isActive) return const <DebugLogEntry>[];
    return _store.snapshot().where(filter.matches).toList();
  }

  /// Marks a single error entry as read by [entryId].
  ///
  /// Returns `true` if the entry was an unread error and [unreadErrorCount]
  /// decremented; returns `false` if inactive, not found, non-error, or already read.
  bool markErrorAsRead(int entryId) {
    if (!isActive || entryId <= _lastAcknowledgedErrorId) return false;
    if (_individuallyReadErrorIds.contains(entryId)) return false;

    for (final entry in _store.snapshot()) {
      if (entry.id == entryId) {
        if (!entry.level.isError) return false;
        _individuallyReadErrorIds.add(entryId);
        if (_unreadErrorCount > 0) {
          _unreadErrorCount--;
        }
        notifyListeners();
        return true;
      }
    }
    return false;
  }

  /// Marks all currently stored error entries as read without deleting any logs.
  void markAllErrorsAsRead() {
    if (!isActive) return;
    _lastAcknowledgedErrorId = _latestIngestedId;
    _individuallyReadErrorIds.clear();
    if (_unreadErrorCount != 0) {
      _unreadErrorCount = 0;
      notifyListeners();
    }
  }

  /// Removes a single entry by [id].
  ///
  /// Returns `true` if an entry was removed; `false` if inactive or not found.
  bool removeEntry(int id) {
    if (!isActive) return false;
    final removed = _store.removeById(id);
    if (removed == null) return false;

    _decrementUnreadIfNeeded(removed);
    notifyListeners();
    return true;
  }

  /// Removes all error-level entries while preserving non-error logs.
  ///
  /// Returns the number of removed error entries.
  int clearErrors() {
    if (!isActive) return 0;
    final removedCount = _store.clearErrors();
    final hadUnread = _unreadErrorCount > 0;
    _lastAcknowledgedErrorId = _latestIngestedId;
    _individuallyReadErrorIds.clear();
    _unreadErrorCount = 0;
    if (removedCount > 0 || hadUnread) {
      notifyListeners();
    }
    return removedCount;
  }

  /// Removes all non-error entries while preserving error entries and unread count.
  ///
  /// Returns the number of removed non-error entries.
  int clearLogsOnly() {
    if (!isActive) return 0;
    final removedCount = _store.clearLogsOnly();
    if (removedCount > 0) {
      notifyListeners();
    }
    return removedCount;
  }

  /// Clears stored log entries and resets [droppedCount] and [unreadErrorCount].
  void clear() {
    if (!isActive) return;
    _store.clear();
    _lastAcknowledgedErrorId = _latestIngestedId;
    _individuallyReadErrorIds.clear();
    _unreadErrorCount = 0;
    notifyListeners();
  }

  final JsonExporter _jsonExporter = const JsonExporter();
  final TextExporter _textExporter = const TextExporter();

  /// Exports stored entries matching [filter] as a schema v1 JSON string.
  String exportJson({DebugLogFilter filter = const DebugLogFilter()}) {
    if (BuildMode.isRelease) return '';
    if (!isActive) {
      return _jsonExporter.export(
        entries: const <DebugLogEntry>[],
        config: config,
        totalEntries: 0,
        droppedCount: 0,
        filter: filter,
      );
    }
    final filtered = query(filter);
    return _jsonExporter.export(
      entries: filtered,
      config: config,
      totalEntries: _store.length,
      droppedCount: _store.droppedCount,
      filter: filter,
    );
  }

  /// Exports stored entries matching [filter] as formatted plain text.
  String exportText({DebugLogFilter filter = const DebugLogFilter()}) {
    if (BuildMode.isRelease) return '';
    if (!isActive) {
      return _textExporter.export(
        entries: const <DebugLogEntry>[],
        droppedCount: 0,
      );
    }
    final filtered = query(filter);
    return _textExporter.export(
      entries: filtered,
      droppedCount: _store.droppedCount,
    );
  }

  /// Opens the dashboard overlay.
  void openDashboard() {
    if (!isActive || _isDashboardOpen) return;
    _isDashboardOpen = true;
    notifyListeners();
  }

  /// Closes the dashboard overlay.
  void closeDashboard() {
    if (!isActive || !_isDashboardOpen) return;
    _isDashboardOpen = false;
    notifyListeners();
  }

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _notificationScheduled = false;
    _isDashboardOpen = false;
    ErrorHookRegistry.instance.unregisterSink(this);
    _store.clear();
    _individuallyReadErrorIds.clear();
    _unreadErrorCount = 0;
    // Notify listeners once so mounted observers know the controller is disposed (L-8)
    notifyListeners();
    super.dispose();
  }

  /// Ingests an uncaught error into this controller's service pipeline (E-3, E-4).
  @internal
  void logUncaught(
    DebugLogLevel level,
    String message, {
    String? tag,
    String? subTag,
    Object? error,
    StackTrace? stackTrace,
    Map<String, Object?>? metadata,
    Object? json,
  }) {
    if (!isActive) return;
    _service.log(
      level,
      message,
      tag: tag,
      subTag: subTag,
      error: error,
      stackTrace: stackTrace,
      metadata: metadata,
      json: json,
      isUncaught: true,
    );
  }

  @override
  void addListener(VoidCallback listener) {
    if (_isDisposed) return;
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    if (_isDisposed) return;
    super.removeListener(listener);
  }
}
