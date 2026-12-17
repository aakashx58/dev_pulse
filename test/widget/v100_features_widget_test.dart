import 'package:dev_pulse/dev_pulse.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('v1.0.0 Features Integration & Dashboard Widget Tests', () {
    testWidgets(
      'Normal & Errors tabs: expanding error decrements unreadErrorCount once; Errors tab auto-resets only when opted in',
      (tester) async {
        // 1. Default config (autoMarkErrorsReadOnErrorsTab == false)
        final controller = DebugBubbleController();
        controller.log(DebugLogLevel.info, 'Normal log');
        controller.log(DebugLogLevel.error, 'First error');
        controller.log(DebugLogLevel.critical, 'Second error');

        await tester.pumpWidget(
          MaterialApp(
            home: DebugBubble(
              controller: controller,
              child: const Scaffold(body: Center(child: Text('Host App'))),
            ),
          ),
        );

        // Bubble shows 2 unread errors
        expect(controller.unreadErrorCount, 2);
        expect(find.text('2'), findsOneWidget);

        // Open dashboard (starts on Logs tab)
        await tester.tap(find.byKey(const Key('dev_pulse_icon')));
        await tester.pumpAndSettle();

        expect(controller.isDashboardOpen, isTrue);
        expect(controller.unreadErrorCount, 2);

        // Expand 'First error' on Logs tab -> unreadErrorCount drops to 1
        await tester.tap(find.text('First error'));
        await tester.pumpAndSettle();
        expect(controller.unreadErrorCount, 1);

        // Collapse and re-expand 'First error' -> must not double-decrement
        await tester.tap(find.byTooltip('Collapse'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('First error'));
        await tester.pumpAndSettle();
        expect(controller.unreadErrorCount, 1);

        // Expand normal info log -> unreadErrorCount stays 1
        await tester.tap(find.text('Normal log'));
        await tester.pumpAndSettle();
        expect(controller.unreadErrorCount, 1);

        // Switch to Errors tab with default config -> unreadErrorCount stays 1
        await tester.tap(find.text('Errors'));
        await tester.pumpAndSettle();
        expect(controller.unreadErrorCount, 1);

        // Expand remaining error on Errors tab -> unreadErrorCount drops to 0
        await tester.tap(find.text('Second error'));
        await tester.pumpAndSettle();
        expect(controller.unreadErrorCount, 0);
        expect(controller.errorCount, 2);

        controller.dispose();

        // 2. Opt-in config (autoMarkErrorsReadOnErrorsTab == true)
        final optInController = DebugBubbleController(
          config: const DebugBubbleConfig(autoMarkErrorsReadOnErrorsTab: true),
        );
        optInController.log(DebugLogLevel.error, 'Err A');
        optInController.log(DebugLogLevel.error, 'Err B');

        await tester.pumpWidget(
          MaterialApp(
            home: DebugBubble(
              controller: optInController,
              child: const Scaffold(body: Center(child: Text('Host App'))),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('dev_pulse_icon')));
        await tester.pumpAndSettle();
        expect(optInController.unreadErrorCount, 2);

        // Switching to Errors tab with opt-in resets unreadErrorCount to 0 immediately
        await tester.tap(find.text('Errors'));
        await tester.pump();
        expect(optInController.unreadErrorCount, 0);
        expect(optInController.errorCount, 2);

        optInController.dispose();
      },
    );

    testWidgets(
      'Single log delete works from expanded row and EntryDetailView',
      (tester) async {
        final controller = DebugBubbleController();
        controller.log(DebugLogLevel.info, 'Row delete target');
        controller.log(DebugLogLevel.error, 'Detail delete target');

        await tester.pumpWidget(
          MaterialApp(
            home: DebugBubble(
              controller: controller,
              child: const Scaffold(body: SizedBox()),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('dev_pulse_icon')));
        await tester.pumpAndSettle();
        expect(controller.entryCount, 2);

        // 1. Delete from expanded row in LogListView
        await tester.tap(find.text('Row delete target'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Delete entry'));
        await tester.pumpAndSettle();

        expect(controller.entryCount, 1);
        expect(find.text('Row delete target'), findsNothing);
        expect(find.text('Entry deleted'), findsOneWidget);

        // 2. Open full detail for remaining error and delete from EntryDetailView
        await tester.tap(find.text('Detail delete target'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Open full page'));
        await tester.pumpAndSettle();

        expect(find.byTooltip('Back to list'), findsOneWidget);
        await tester.tap(find.byTooltip('Delete entry'));
        await tester.pumpAndSettle();

        expect(controller.entryCount, 0);
        expect(controller.errorCount, 0);
        expect(controller.unreadErrorCount, 0);
        expect(find.byTooltip('Back to list'), findsNothing);

        controller.dispose();
      },
    );

    testWidgets('Dashboard overflow menu executes granular clear options', (
      tester,
    ) async {
      final controller = DebugBubbleController();
      controller.log(DebugLogLevel.info, 'Info A');
      controller.log(DebugLogLevel.error, 'Error A');

      await tester.pumpWidget(
        MaterialApp(
          home: DebugBubble(
            controller: controller,
            child: const Scaffold(body: SizedBox()),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('dev_pulse_icon')));
      await tester.pumpAndSettle();

      // Clear errors only
      await tester.tap(find.byTooltip('More actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear errors only'));
      await tester.pumpAndSettle();
      expect(controller.errorCount, 0);
      expect(controller.entryCount, 1);

      // Add another error, then Clear logs only
      controller.log(DebugLogLevel.error, 'Error B');
      await tester.pump();
      expect(controller.entryCount, 2);

      await tester.tap(find.byTooltip('More actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear logs only'));
      await tester.pumpAndSettle();
      expect(controller.errorCount, 1);
      expect(controller.entryCount, 1);
      expect(controller.unreadErrorCount, 1);

      // Mark errors read via overflow menu
      await tester.tap(find.byTooltip('More actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark errors read'));
      await tester.pumpAndSettle();
      expect(controller.unreadErrorCount, 0);
      expect(controller.entryCount, 1);

      controller.dispose();
    });

    testWidgets(
      'Custom dashboard tabs render cleanly without overflow on narrow viewport',
      (tester) async {
        tester.view.physicalSize = const Size(320, 480);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final controller = DebugBubbleController(
          config: DebugBubbleConfig(
            customTabs: [
              DebugCustomTab(
                title: 'Tools',
                icon: Icons.build,
                builder: (_) => const Center(child: Text('Custom Tools Body')),
              ),
              DebugCustomTab(
                title: 'Env',
                builder: (_) => const Center(child: Text('Environment Body')),
              ),
            ],
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: DebugBubble(
              controller: controller,
              child: const Scaffold(body: SizedBox()),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('dev_pulse_icon')));
        await tester.pumpAndSettle();

        expect(find.text('Tools'), findsOneWidget);
        expect(find.text('Env'), findsOneWidget);

        await tester.ensureVisible(find.text('Tools'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tools'));
        await tester.pumpAndSettle();
        expect(find.text('Custom Tools Body'), findsOneWidget);

        await tester.ensureVisible(find.text('Env'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Env'));
        await tester.pumpAndSettle();
        expect(find.text('Environment Body'), findsOneWidget);

        controller.dispose();
      },
    );

    testWidgets(
      'Search & filter bar is collapsed by default and toggles via search icon',
      (tester) async {
        final controller = DebugBubbleController();
        controller.log(DebugLogLevel.info, 'Alpha event');
        controller.log(DebugLogLevel.warning, 'Beta event');

        await tester.pumpWidget(
          MaterialApp(
            home: DebugBubble(
              controller: controller,
              child: const Scaffold(body: SizedBox()),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('dev_pulse_icon')));
        await tester.pumpAndSettle();

        // Collapsed by default -> TextField hidden, compact FilterChips visible
        expect(find.byType(TextField), findsNothing);
        expect(find.byType(FilterChip), findsWidgets);

        // Tap search toggle -> expands search bar
        await tester.tap(find.byTooltip('Toggle search & filters'));
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsOneWidget);
        expect(find.byType(FilterChip), findsWidgets);

        // Apply a search query, then collapse -> filter stays active
        await tester.enterText(find.byType(TextField), 'Alpha');
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        expect(find.text('Beta event'), findsNothing);

        await tester.tap(find.byTooltip('Toggle search & filters'));
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsNothing);
        expect(find.text('Alpha event'), findsOneWidget);

        controller.dispose();
      },
    );
  });
}



