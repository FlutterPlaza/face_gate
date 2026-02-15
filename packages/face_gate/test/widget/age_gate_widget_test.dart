import 'package:face_gate/face_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAgeEstimationProvider extends Mock implements AgeEstimationProvider {}

class FakeFaceImage extends Fake implements FaceImage {}

void main() {
  late MockAgeEstimationProvider mockProvider;

  setUpAll(() {
    registerFallbackValue(FakeFaceImage());
  });

  setUp(() {
    mockProvider = MockAgeEstimationProvider();
    when(() => mockProvider.name).thenReturn('Mock');
    when(() => mockProvider.capabilities).thenReturn(
      const ProviderCapabilities(
        supportsOnDevice: true,
        supportsLiveness: false,
        supportedPlatforms: [TargetPlatform.android],
        outputType: AgeOutputType.exact,
      ),
    );
  });

  group('AgeGateWidget', () {
    testWidgets('shows consent screen initially', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AgeGateWidget(
              minimumAge: 18,
              provider: mockProvider,
              onVerified: (_) {},
              onDenied: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('Age Verification'), findsOneWidget);
      expect(find.text('I Agree'), findsOneWidget);
      expect(find.text('Decline'), findsOneWidget);
    });

    testWidgets('calls onConsentDeclined when Decline is tapped',
        (tester) async {
      var consentDeclined = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AgeGateWidget(
              minimumAge: 18,
              provider: mockProvider,
              onVerified: (_) {},
              onDenied: (_) {},
              onConsentDeclined: () => consentDeclined = true,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Decline'));
      expect(consentDeclined, isTrue);
    });

    testWidgets('displays default consent text', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AgeGateWidget(
              minimumAge: 18,
              provider: mockProvider,
              onVerified: (_) {},
              onDenied: (_) {},
            ),
          ),
        ),
      );

      expect(
        find.text(ConsentDialog.defaultConsentText),
        findsOneWidget,
      );
    });

    testWidgets('displays custom consent text', (tester) async {
      const customText = 'Custom consent text here.';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AgeGateWidget(
              minimumAge: 18,
              provider: mockProvider,
              consentText: customText,
              onVerified: (_) {},
              onDenied: (_) {},
            ),
          ),
        ),
      );

      expect(find.text(customText), findsOneWidget);
    });
  });
}
