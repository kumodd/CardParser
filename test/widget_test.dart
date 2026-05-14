// Smoke test for the HomeScreen widget.
// Verifies that the home screen renders without errors, shows the correct
// title and both scan action buttons.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:card_parser/main.dart';

void main() {
  group('HomeScreen — smoke tests', () {
    testWidgets('renders without errors', (WidgetTester tester) async {
      await tester.pumpWidget(const SmartOcrScannerApp());
      // Allow any animations to settle
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows app title text', (WidgetTester tester) async {
      await tester.pumpWidget(const SmartOcrScannerApp());
      await tester.pump();
      // The heading contains 'Smart OCR' (split across two lines via \n)
      expect(find.textContaining('Smart OCR'), findsWidgets);
    });

    testWidgets('shows Scan Card button', (WidgetTester tester) async {
      await tester.pumpWidget(const SmartOcrScannerApp());
      await tester.pump();
      expect(find.byKey(const Key('scan_card_button')), findsOneWidget);
    });

    testWidgets('shows Scan Passbook button', (WidgetTester tester) async {
      await tester.pumpWidget(const SmartOcrScannerApp());
      await tester.pump();
      expect(find.byKey(const Key('scan_passbook_button')), findsOneWidget);
    });

    testWidgets('shows offline/private footer', (WidgetTester tester) async {
      await tester.pumpWidget(const SmartOcrScannerApp());
      await tester.pump();
      expect(find.textContaining('offline'), findsOneWidget);
    });
  });
}
