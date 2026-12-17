import 'package:dev_pulse/dev_pulse.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DebugBubbleController Unread Error Tracking (v0.3.0 T1.2)', () {
    test('increments unreadErrorCount only for error and critical levels', () {
      final controller = DebugBubbleController();

      controller.log(DebugLogLevel.debug, 'd');
      controller.log(DebugLogLevel.info, 'i');
      controller.log(DebugLogLevel.warning, 'w');
      controller.log(DebugLogLevel.success, 's');
      expect(controller.errorCount, 0);
      expect(controller.unreadErrorCount, 0);

      controller.log(DebugLogLevel.error, 'e1');
      controller.log(DebugLogLevel.critical, 'c1');
      expect(controller.errorCount, 2);
      expect(controller.unreadErrorCount, 2);

      controller.dispose();
    });

    test('markErrorAsRead decrements unreadErrorCount once per error and handles negative cases', () {
      final controller = DebugBubbleController();
      controller.log(DebugLogLevel.info, 'info');
      controller.log(DebugLogLevel.error, 'err1');
      controller.log(DebugLogLevel.critical, 'crit1');

      final entries = controller.entries;
      final infoEntry = entries[0];
      final errEntry = entries[1];
      final critEntry = entries[2];

      expect(controller.isEntryRead(infoEntry), isTrue);
      expect(controller.isEntryRead(errEntry), isFalse);
      expect(controller.isEntryRead(critEntry), isFalse);
      expect(controller.unreadErrorCount, 2);

      // Negative cases: invalid/non-existent/non-error IDs
      expect(controller.markErrorAsRead(0), isFalse);
      expect(controller.markErrorAsRead(-10), isFalse);
      expect(controller.markErrorAsRead(999), isFalse);
      expect(controller.markErrorAsRead(infoEntry.id), isFalse);
      expect(controller.unreadErrorCount, 2);

      // Valid single error read
      expect(controller.markErrorAsRead(errEntry.id), isTrue);
      expect(controller.isEntryRead(errEntry), isTrue);
      expect(controller.isEntryRead(critEntry), isFalse);
      expect(controller.unreadErrorCount, 1);

      // Duplicate read on same error must be a no-op
      expect(controller.markErrorAsRead(errEntry.id), isFalse);
      expect(controller.unreadErrorCount, 1);

      // Mark second error read
      expect(controller.markErrorAsRead(critEntry.id), isTrue);
      expect(controller.unreadErrorCount, 0);

      controller.dispose();
    });

    test('markAllErrorsAsRead resets unreadErrorCount without deleting logs and tracks new errors', () {
      final controller = DebugBubbleController();
      controller.log(DebugLogLevel.info, 'i1');
      controller.log(DebugLogLevel.error, 'e1');
      controller.log(DebugLogLevel.critical, 'c1');

      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.markAllErrorsAsRead();
      expect(controller.unreadErrorCount, 0);
      expect(controller.errorCount, 2);
      expect(controller.entryCount, 3);
      expect(notifications, 1);
      expect(controller.entries.every(controller.isEntryRead), isTrue);

      // Calling markAllErrorsAsRead when already 0 does not notify
      controller.markAllErrorsAsRead();
      expect(notifications, 1);

      // New error after markAllErrorsAsRead becomes unread
      controller.log(DebugLogLevel.error, 'e2');
      expect(controller.unreadErrorCount, 1);
      expect(controller.errorCount, 3);
      expect(controller.isEntryRead(controller.entries.last), isFalse);

      controller.dispose();
    });

    test('ring-buffer eviction adjusts unreadErrorCount without double-decrementing read errors', () {
      final controller = DebugBubbleController(
        config: const DebugBubbleConfig(maxEntries: 2),
      );

      controller.log(DebugLogLevel.error, 'e1'); // id 1 (will be marked read)
      controller.log(DebugLogLevel.error, 'e2'); // id 2 (remains unread)
      expect(controller.unreadErrorCount, 2);

      final e1 = controller.entries[0];
      expect(controller.markErrorAsRead(e1.id), isTrue);
      expect(controller.unreadErrorCount, 1);

      // Evict e1 (already read) -> unreadErrorCount stays 1 (for e2)
      controller.log(DebugLogLevel.info, 'i3');
      expect(controller.unreadErrorCount, 1);
      expect(controller.errorCount, 1);

      // Evict e2 (unread) -> unreadErrorCount decrements to 0
      controller.log(DebugLogLevel.info, 'i4');
      expect(controller.unreadErrorCount, 0);
      expect(controller.errorCount, 0);

      controller.dispose();
    });
  });

  group('DebugBubbleController Granular Clear & Single Delete (v0.3.0 T1.2)', () {
    test(
      'removeEntry updates store, errorCount, and unreadErrorCount accurately',
      () {
        final controller = DebugBubbleController();
        controller.log(DebugLogLevel.info, 'i1');
        controller.log(DebugLogLevel.error, 'e1-read');
        controller.log(DebugLogLevel.error, 'e2-unread');

        final entries = controller.entries;
        expect(controller.markErrorAsRead(entries[1].id), isTrue);
        expect(controller.unreadErrorCount, 1);
        expect(controller.errorCount, 2);

        // Remove already-read error: errorCount -> 1, unreadErrorCount stays 1
        expect(controller.removeEntry(entries[1].id), isTrue);
        expect(controller.errorCount, 1);
        expect(controller.unreadErrorCount, 1);
        expect(controller.entryCount, 2);

        // Remove unread error: errorCount -> 0, unreadErrorCount -> 0
        expect(controller.removeEntry(entries[2].id), isTrue);
        expect(controller.errorCount, 0);
        expect(controller.unreadErrorCount, 0);
        expect(controller.entryCount, 1);

        // Remove non-existent ID returns false
        expect(controller.removeEntry(entries[2].id), isFalse);
        expect(controller.removeEntry(999), isFalse);

        // Remove info log
        expect(controller.removeEntry(entries[0].id), isTrue);
        expect(controller.entryCount, 0);

        controller.dispose();
      },
    );

    test('clearErrors removes only errors and resets unreadErrorCount', () {
      final controller = DebugBubbleController();
      controller.log(DebugLogLevel.debug, 'd1');
      controller.log(DebugLogLevel.error, 'e1');
      controller.log(DebugLogLevel.info, 'i1');
      controller.log(DebugLogLevel.critical, 'c1');

      expect(controller.clearErrors(), 2);
      expect(controller.errorCount, 0);
      expect(controller.unreadErrorCount, 0);
      expect(controller.entryCount, 2);
      expect(
        controller.entries.map((e) => e.message).toList(),
        equals(['d1', 'i1']),
      );

      // Calling again when no errors exist returns 0
      expect(controller.clearErrors(), 0);

      controller.dispose();
    });

    test('clearLogsOnly preserves errors and their read/unread state', () {
      final controller = DebugBubbleController();
      controller.log(DebugLogLevel.debug, 'd1');
      controller.log(DebugLogLevel.error, 'e1-read');
      controller.log(DebugLogLevel.info, 'i1');
      controller.log(DebugLogLevel.critical, 'c1-unread');

      final readErr = controller.entries[1];
      final unreadCrit = controller.entries[3];
      expect(controller.markErrorAsRead(readErr.id), isTrue);
      expect(controller.unreadErrorCount, 1);

      expect(controller.clearLogsOnly(), 2);
      expect(controller.entryCount, 2);
      expect(controller.errorCount, 2);
      expect(controller.unreadErrorCount, 1);
      expect(controller.isEntryRead(readErr), isTrue);
      expect(controller.isEntryRead(unreadCrit), isFalse);

      // Calling again when only errors remain returns 0
      expect(controller.clearLogsOnly(), 0);

      controller.dispose();
    });

    test('inactive and disposed controllers safely reject all operations', () {
      final disabled = DebugBubbleController(
        config: const DebugBubbleConfig(enabled: false),
      );
      expect(disabled.markErrorAsRead(1), isFalse);
      disabled.markAllErrorsAsRead();
      expect(disabled.removeEntry(1), isFalse);
      expect(disabled.clearErrors(), 0);
      expect(disabled.clearLogsOnly(), 0);
      disabled.dispose();

      final disposed = DebugBubbleController();
      disposed.log(DebugLogLevel.error, 'e1');
      final id = disposed.entries.single.id;
      disposed.dispose();

      expect(disposed.markErrorAsRead(id), isFalse);
      disposed.markAllErrorsAsRead();
      expect(disposed.removeEntry(id), isFalse);
      expect(disposed.clearErrors(), 0);
      expect(disposed.clearLogsOnly(), 0);
    });
  });
}


