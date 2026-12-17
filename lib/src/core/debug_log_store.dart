import 'debug_log_entry.dart';

/// In-memory bounded store for sanitized [DebugLogEntry] instances.
///
/// Implements a ring-buffer-like store bounded by [maxEntries]. When capacity
/// is reached, the single oldest entry is evicted first and [droppedCount] is
/// incremented.
///
/// Internal in 0.1.0 per DATA_MODELS.md §5 and PROJECT_SPEC.md (D-06, D-23).
class DebugLogStore {
  /// Creates a bounded store with the specified [maxEntries] capacity limit.
  ///
  /// [maxEntries] must be >= 1. Optional [onEvicted] is invoked whenever an
  /// oldest entry is evicted due to capacity.
  DebugLogStore({required this.maxEntries, this.onEvicted})
    : assert(maxEntries >= 1, 'maxEntries must be >= 1') {
    if (maxEntries < 1) {
      throw ArgumentError.value(
        maxEntries,
        'maxEntries',
        'Capacity must be >= 1.',
      );
    }
  }

  /// Maximum number of entries this store can retain simultaneously.
  final int maxEntries;

  /// Optional callback invoked when an entry is evicted due to capacity.
  final void Function(DebugLogEntry evicted)? onEvicted;

  final List<DebugLogEntry> _entries = <DebugLogEntry>[];
  int _droppedCount = 0;
  int _errorCount = 0;
  List<DebugLogEntry>? _cachedSnapshot;

  /// Number of entries currently stored in the buffer (always <= [maxEntries]).
  int get length => _entries.length;

  /// Whether the store currently contains zero entries.
  bool get isEmpty => _entries.isEmpty;

  /// Whether the store currently contains at least one entry.
  bool get isNotEmpty => _entries.isNotEmpty;

  /// Number of entries evicted due to exceeding [maxEntries] capacity since
  /// creation or the last [clear] call (D-23).
  int get droppedCount => _droppedCount;

  /// Number of entries currently stored whose level represents an error (`level.isError`).
  int get errorCount => _errorCount;

  /// Appends [entry] to the store.
  ///
  /// If [length] equals [maxEntries], the single oldest entry is evicted,
  /// [droppedCount] is incremented by 1, [errorCount] is decremented if the
  /// evicted entry was an error, and the new entry is appended.
  ///
  /// Invalidates any previously cached [snapshot].
  void add(DebugLogEntry entry) {
    while (_entries.length >= maxEntries) {
      final evicted = _entries.removeAt(0);
      _droppedCount++;
      if (evicted.level.isError) {
        _errorCount--;
      }
      onEvicted?.call(evicted);
    }

    _entries.add(entry);
    if (entry.level.isError) {
      _errorCount++;
    }
    _cachedSnapshot = null;
  }

  /// Returns an unmodifiable view of stored entries from oldest to newest.
  ///
  /// The result is cached until the next mutation ([add] or [clear]).
  List<DebugLogEntry> snapshot() {
    return _cachedSnapshot ??= List<DebugLogEntry>.unmodifiable(_entries);
  }

  /// Removes and returns the entry with the given [id], or `null` if not found.
  ///
  /// Decrements [errorCount] if the removed entry represented an error.
  DebugLogEntry? removeById(int id) {
    final index = _entries.indexWhere((e) => e.id == id);
    if (index == -1) return null;

    final removed = _entries.removeAt(index);
    if (removed.level.isError) {
      _errorCount--;
    }
    _cachedSnapshot = null;
    return removed;
  }

  /// Removes all error-level entries (`level.isError == true`), keeping non-error logs.
  ///
  /// Returns the number of removed error entries. Does not reset [droppedCount].
  int clearErrors() {
    if (_errorCount == 0) return 0;

    final before = _entries.length;
    _entries.removeWhere((e) => e.level.isError);
    final removedCount = before - _entries.length;
    _errorCount = 0;
    if (removedCount > 0) {
      _cachedSnapshot = null;
    }
    return removedCount;
  }

  /// Removes all non-error entries (`level.isError == false`), keeping error entries.
  ///
  /// Returns the number of removed entries. Does not reset [droppedCount].
  int clearLogsOnly() {
    final nonErrorCount = _entries.length - _errorCount;
    if (nonErrorCount <= 0) return 0;

    final before = _entries.length;
    _entries.removeWhere((e) => !e.level.isError);
    final removedCount = before - _entries.length;
    if (removedCount > 0) {
      _cachedSnapshot = null;
    }
    return removedCount;
  }

  /// Clears all entries from the store and resets [droppedCount] and [errorCount] to 0.
  ///
  /// Monotonic entry IDs are managed externally by the controller/service and
  /// are not reset by clearing the store (DATA_MODELS.md §5).
  void clear() {
    _entries.clear();
    _droppedCount = 0;
    _errorCount = 0;
    _cachedSnapshot = const <DebugLogEntry>[];
  }
}
