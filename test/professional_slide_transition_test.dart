import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:attendance_admin/widgets/professional_slide_view.dart';

void main() {
  testWidgets(
    'ProfessionalSlideView executes silent and professional slide transitions and preserves state',
    (WidgetTester tester) async {
      int activeIndex = 0;
      final controller = TextEditingController(text: 'Preserved Data On Tab 0');
      addTearDown(() => controller.dispose());

      final pages = [
        TextField(
          key: const ValueKey('input_page_0'),
          controller: controller,
        ),
        const Center(
          child: Text('Page 1 Content'),
        ),
        const Center(
          child: Text('Page 2 Content'),
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: ProfessionalSlideView(
                  index: activeIndex,
                  duration: const Duration(milliseconds: 200),
                  children: pages,
                ),
                bottomNavigationBar: Row(
                  children: [
                    ElevatedButton(
                      onPressed: () => setState(() => activeIndex = 0),
                      child: const Text('Tab 0'),
                    ),
                    ElevatedButton(
                      onPressed: () => setState(() => activeIndex = 1),
                      child: const Text('Tab 1'),
                    ),
                    ElevatedButton(
                      onPressed: () => setState(() => activeIndex = 2),
                      child: const Text('Tab 2'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      // Initially on Page 0
      expect(find.text('Preserved Data On Tab 0'), findsOneWidget);
      expect(find.text('Page 1 Content'), findsNothing);

      // Modify the text input on Page 0 to verify state retention
      await tester.enterText(
        find.byKey(const ValueKey('input_page_0')),
        'Custom User Text Saved',
      );
      await tester.pump();
      expect(find.text('Custom User Text Saved'), findsOneWidget);

      // Navigate to Tab 1 (forward slide transition)
      await tester.tap(find.text('Tab 1'));
      // Pump halfway through the 200ms transition
      await tester.pump(const Duration(milliseconds: 100));

      // Both outgoing and incoming pages are in transition
      expect(find.byType(SlideTransition), findsWidgets);
      expect(find.byType(FadeTransition), findsWidgets);

      // Settle transition
      await tester.pumpAndSettle();

      // Page 1 is now active
      expect(find.text('Page 1 Content'), findsOneWidget);

      // Navigate back to Tab 0 (backward slide transition)
      await tester.tap(find.text('Tab 0'));
      await tester.pump(const Duration(milliseconds: 100));

      // Transition is active
      expect(find.byType(SlideTransition), findsWidgets);

      await tester.pumpAndSettle();

      // Page 0 content is visible AND the custom input state was preserved without being wiped!
      expect(find.text('Custom User Text Saved'), findsOneWidget);
    },
  );

  testWidgets(
    'SilentSlidePageTransitionsBuilder builds smooth slide transition for routes',
    (WidgetTester tester) async {
      const builder = SilentSlidePageTransitionsBuilder();

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            pageTransitionsTheme: const PageTransitionsTheme(
              builders: {
                TargetPlatform.android: builder,
                TargetPlatform.windows: builder,
              },
            ),
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const Scaffold(
                        body: Text('Second Route Screen'),
                      ),
                    ),
                  );
                },
                child: const Text('Push Route'),
              ),
            ),
          ),
        ),
      );

      // Tap push
      await tester.tap(find.text('Push Route'));
      // Pump halfway through route transition
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.byType(SlideTransition), findsWidgets);
      expect(find.byType(FadeTransition), findsWidgets);

      await tester.pumpAndSettle();
      expect(find.text('Second Route Screen'), findsOneWidget);
    },
  );
}
