/// Action performed when the user double-taps the floating debug bubble.
enum BubbleDoubleTapAction {
  /// Disables double-tap handling so single-tap opens the dashboard with zero delay.
  none,

  /// Opens a compact quick-clear menu near the floating bubble.
  showClearMenu,

  /// Clears all stored logs and errors immediately.
  clearAll,

  /// Clears only error and critical entries, preserving non-error logs.
  clearErrors,

  /// Clears only non-error entries, preserving error entries.
  clearLogsOnly,

  /// Marks all errors as read (resets the unread badge) without deleting logs.
  markAllErrorsRead,

  /// Invokes [DebugBubbleConfig.onBubbleDoubleTap].
  custom,
}
