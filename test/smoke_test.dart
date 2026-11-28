import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medai/main.dart';

void main() {
  testWidgets('opens on the chat page', (WidgetTester tester) async {
    await tester.pumpWidget(const MedAiApp());
    await tester.pumpAndSettle();

    expect(find.text('Ask MedAI anything…'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_downward_rounded), findsOneWidget);
  });

  testWidgets('swiping moves between the three pages', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MedAiApp());
    await tester.pumpAndSettle();

    // Chat -> Reminders.
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Reminders'), findsWidgets);
    expect(find.text('Add reminder'), findsOneWidget);

    // Reminders -> Analytics.
    await tester.fling(find.byType(PageView), const Offset(900, 0), 1400);
    await tester.pumpAndSettle();
    expect(find.text('Analytics'), findsOneWidget);
    expect(find.text('No meals logged yet'), findsWidgets);
  });
}
