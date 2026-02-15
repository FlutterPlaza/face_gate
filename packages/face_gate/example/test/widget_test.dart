import 'package:flutter_test/flutter_test.dart';

import 'package:face_gate_example/main.dart';

void main() {
  testWidgets('App renders home page', (WidgetTester tester) async {
    await tester.pumpWidget(const FaceGateExampleApp());

    expect(find.text('FaceGate Example'), findsOneWidget);
    expect(find.text('Start Age Verification'), findsOneWidget);
  });
}
