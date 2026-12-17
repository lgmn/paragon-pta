import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Basic widget smoke test',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text('Paragon PTA'),
          ),
        ),
      ),
    );

    expect(find.text('Paragon PTA'), findsOneWidget);
  });
}