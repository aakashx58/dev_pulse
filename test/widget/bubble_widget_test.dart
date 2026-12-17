import 'package:dev_pulse/dev_pulse.dart';
import 'package:dev_pulse/src/ui/bubble.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FloatingBubble Widget Tests (T3.2, UI_UX_SPEC Â§1)', () {
    testWidgets('Renders 56x56 circular bubble with bug icon', (tester) async {
      final controller = DebugBubbleController();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(children: [FloatingBubble(controller: controller)]),
          ),
        ),
      );

      final bubbleFinder = find.byType(FloatingBubble);
      expect(bubbleFinder, findsOneWidget);

      final iconFinder = find.byKey(const Key('dev_pulse_icon'));
      expect(iconFinder, findsOneWidget);

      final containerFinder = find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.constraints?.minWidth == 56.0 &&
            w.constraints?.minHeight == 56.0,
      );
      expect(containerFinder, findsOneWidget);

      controller.dispose();
    });

    testWidgets('Tapping bubble opens dashboard', (tester) async {
      final controller = DebugBubbleController();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(children: [FloatingBubble(controller: controller)]),
          ),
        ),
      );

      expect(controller.isDashboardOpen, isFalse);

      await tester.tap(find.byType(FloatingBubble));
      await tester.pump();

      expect(controller.isDashboardOpen, isTrue);
      controller.dispose();
    });

    testWidgets('Error badge is hidden when errorCount is 0', (tester) async {
      final controller = DebugBubbleController();
      controller.log(DebugLogLevel.info, 'Regular info message');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(children: [FloatingBubble(controller: controller)]),
          ),
        ),
      );

      expect(find.text('0'), findsNothing);
      expect(find.text('1'), findsNothing);

      controller.dispose();
    });

    testWidgets('Error badge displays formatted count when errors exist', (
      tester,
    ) async {
      final controller = DebugBubbleController();
      controller.log(DebugLogLevel.error, 'Error 1');
      controller.log(DebugLogLevel.critical, 'Critical 1');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(children: [FloatingBubble(controller: controller)]),
          ),
        ),
      );

      expect(find.text('2'), findsOneWidget);

      // Decreases reactively on clear
      controller.clear();
      await tester.pump();
      expect(find.text('2'), findsNothing);

      controller.dispose();
    });

    testWidgets('Error badge caps at 99+ when errorCount exceeds 99', (
      tester,
    ) async {
      final controller = DebugBubbleController(
        config: const DebugBubbleConfig(maxEntries: 200),
      );
      for (var i = 0; i < 105; i++) {
        controller.log(DebugLogLevel.error, 'Error $i');
      }

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(children: [FloatingBubble(controller: controller)]),
          ),
        ),
      );

      expect(find.text('99+'), findsOneWidget);
      controller.dispose();
    });

    testWidgets(
      'Dragging bubble updates position and snaps to nearest edge on release',
      (tester) async {
        final controller = DebugBubbleController();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Stack(children: [FloatingBubble(controller: controller)]),
            ),
          ),
        );

        final initialTopLeft = tester.getTopLeft(find.byType(FloatingBubble));

        // Drag bubble toward the left side of the screen
        await tester.drag(find.byType(FloatingBubble), const Offset(-500, 50));
        await tester.pumpAndSettle();

        final newTopLeft = tester.getTopLeft(find.byType(FloatingBubble));
        // Should have snapped toward the left edge
        expect(newTopLeft.dx < initialTopLeft.dx, isTrue);

        controller.dispose();
      },
    );

    testWidgets('Semantic label includes error count when errors exist', (
      tester,
    ) async {
      final controller = DebugBubbleController();
      controller.log(DebugLogLevel.error, 'Error item');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(children: [FloatingBubble(controller: controller)]),
          ),
        ),
      );

      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label == 'Open debug dashboard, 1 unread errors',
        ),
        findsOneWidget,
      );

      controller.dispose();
    });

    testWidgets(
      'Badge reflects unreadErrorCount rather than total errorCount',
      (tester) async {
        final controller = DebugBubbleController();
        controller.log(DebugLogLevel.error, 'Error 1');
        controller.log(DebugLogLevel.critical, 'Critical 1');

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Stack(children: [FloatingBubble(controller: controller)]),
            ),
          ),
        );

        expect(find.text('2'), findsOneWidget);

        // Mark one error read -> badge drops to 1
        controller.markErrorAsRead(controller.entries.first.id);
        await tester.pump();
        expect(find.text('1'), findsOneWidget);

        // Mark all read -> badge disappears even though errorCount is still 2
        controller.markAllErrorsAsRead();
        await tester.pump();
        expect(controller.errorCount, 2);
        expect(find.text('1'), findsNothing);
        expect(find.text('2'), findsNothing);

        controller.dispose();
      },
    );

    testWidgets('Double-tap executes configured direct action', (tester) async {
      Future<void> doubleTapBubble(WidgetTester tester) async {
        final center = tester.getCenter(
          find.byKey(const Key('dev_pulse_icon')),
        );
        await tester.tapAt(center);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tapAt(center);
        await tester.pumpAndSettle();
      }

      // 1. clearErrors
      final c1 = DebugBubbleController(
        config: const DebugBubbleConfig(
          doubleTapAction: BubbleDoubleTapAction.clearErrors,
        ),
      );
      c1.log(DebugLogLevel.info, 'keep');
      c1.log(DebugLogLevel.error, 'drop');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(children: [FloatingBubble(controller: c1)]),
          ),
        ),
      );
      await doubleTapBubble(tester);
      expect(c1.errorCount, 0);
      expect(c1.entryCount, 1);
      c1.dispose();

      // 2. clearLogsOnly
      final c2 = DebugBubbleController(
        config: const DebugBubbleConfig(
          doubleTapAction: BubbleDoubleTapAction.clearLogsOnly,
        ),
      );
      c2.log(DebugLogLevel.info, 'drop');
      c2.log(DebugLogLevel.error, 'keep');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(children: [FloatingBubble(controller: c2)]),
          ),
        ),
      );
      await doubleTapBubble(tester);
      expect(c2.errorCount, 1);
      expect(c2.entryCount, 1);
      c2.dispose();

      // 3. markAllErrorsRead
      final c3 = DebugBubbleController(
        config: const DebugBubbleConfig(
          doubleTapAction: BubbleDoubleTapAction.markAllErrorsRead,
        ),
      );
      c3.log(DebugLogLevel.error, 'err');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(children: [FloatingBubble(controller: c3)]),
          ),
        ),
      );
      expect(find.text('1'), findsOneWidget);
      await doubleTapBubble(tester);
      expect(c3.unreadErrorCount, 0);
      expect(c3.errorCount, 1);
      expect(find.text('1'), findsNothing);
      c3.dispose();

      // 4. custom (with callback and negative null-callback safety)
      var customCount = 0;
      final c4 = DebugBubbleController(
        config: DebugBubbleConfig(
          doubleTapAction: BubbleDoubleTapAction.custom,
          onBubbleDoubleTap: () => customCount++,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(children: [FloatingBubble(controller: c4)]),
          ),
        ),
      );
      await doubleTapBubble(tester);
      expect(customCount, 1);
      c4.dispose();
    });

    testWidgets(
      'Double-tap showClearMenu opens compact menu without overflow and runs actions',
      (tester) async {
        tester.view.physicalSize = const Size(320, 480);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final controller = DebugBubbleController(
          config: const DebugBubbleConfig(
            doubleTapAction: BubbleDoubleTapAction.showClearMenu,
          ),
        );
        controller.log(DebugLogLevel.info, 'info');
        controller.log(DebugLogLevel.error, 'err');

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Stack(children: [FloatingBubble(controller: controller)]),
            ),
          ),
        );

        final center = tester.getCenter(
          find.byKey(const Key('dev_pulse_icon')),
        );
        await tester.tapAt(center);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tapAt(center);
        await tester.pumpAndSettle();

        expect(find.text('Mark Errors Read'), findsOneWidget);
        expect(find.text('Clear Errors Only'), findsOneWidget);
        expect(find.text('Clear Logs Only'), findsOneWidget);
        expect(find.text('Clear All Logs'), findsOneWidget);

        // Tap outside scrim -> menu closes without clearing
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        expect(find.text('Clear Errors Only'), findsNothing);
        expect(controller.errorCount, 1);
        expect(controller.entryCount, 2);

        // Re-open menu and tap Clear Errors Only -> menu closes and only error is removed
        await tester.tapAt(center);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tapAt(center);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Clear Errors Only'));
        await tester.pumpAndSettle();
        expect(find.text('Clear Errors Only'), findsNothing);
        expect(controller.errorCount, 0);
        expect(controller.entryCount, 1);

        controller.dispose();
      },
    );
  });
}



