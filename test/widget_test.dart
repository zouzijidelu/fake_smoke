import 'package:flutter_test/flutter_test.dart';

import 'package:smoke/main.dart';
import 'package:smoke/smoke_page.dart';

void main() {
  testWidgets('Smoke page loads', (WidgetTester tester) async {
    await tester.pumpWidget(const SmokeApp());
    expect(find.byType(SmokePage), findsOneWidget);
  });
}
