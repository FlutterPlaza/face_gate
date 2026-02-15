import 'package:face_gate/face_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ConsentDialog', () {
    testWidgets('displays consent text', (tester) async {
      const testText = 'Test consent text for age verification.';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ConsentDialog(
              consentText: testText,
              onAccepted: () {},
              onDeclined: () {},
            ),
          ),
        ),
      );

      expect(find.text(testText), findsOneWidget);
    });

    testWidgets('displays title and face icon', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ConsentDialog(
              consentText: 'test',
              onAccepted: () {},
              onDeclined: () {},
            ),
          ),
        ),
      );

      expect(find.text('Age Verification'), findsOneWidget);
      expect(find.byIcon(Icons.face), findsOneWidget);
    });

    testWidgets('calls onAccepted when I Agree is tapped', (tester) async {
      var accepted = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ConsentDialog(
              consentText: 'test',
              onAccepted: () => accepted = true,
              onDeclined: () {},
            ),
          ),
        ),
      );

      await tester.tap(find.text('I Agree'));
      expect(accepted, isTrue);
    });

    testWidgets('calls onDeclined when Decline is tapped', (tester) async {
      var declined = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ConsentDialog(
              consentText: 'test',
              onAccepted: () {},
              onDeclined: () => declined = true,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Decline'));
      expect(declined, isTrue);
    });

    test('defaultConsentText is not empty', () {
      expect(ConsentDialog.defaultConsentText, isNotEmpty);
    });

    testWidgets('show() returns true on accept', (tester) async {
      bool? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await ConsentDialog.show(context);
              },
              child: const Text('Show'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('I Agree'));
      await tester.pumpAndSettle();

      expect(result, isTrue);
    });

    testWidgets('show() returns false on decline', (tester) async {
      bool? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await ConsentDialog.show(context);
              },
              child: const Text('Show'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Decline'));
      await tester.pumpAndSettle();

      expect(result, isFalse);
    });
  });
}
