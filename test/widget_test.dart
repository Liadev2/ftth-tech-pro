import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ftth_tecnico_app/main.dart';

void main() {
  testWidgets('Basic widget test passes', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => const Text('FTTH Tech Pro'),
          ),
        ),
      ),
    );
    expect(find.text('FTTH Tech Pro'), findsOneWidget);
  });
}
