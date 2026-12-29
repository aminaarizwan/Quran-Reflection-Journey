import 'package:flutter_test/flutter_test.dart';
import 'package:quran_reflection_journey/main.dart';

void main() {
  testWidgets('Quran Reflection Journey smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const QuranReflectionJourneyApp());
  });
}