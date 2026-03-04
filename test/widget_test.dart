import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ftth_tecnico_app/main.dart';  // ← Import actualizado

void main() {
  testWidgets('App inicia correctamente', (WidgetTester tester) async {
    await tester.pumpWidget(const FtthTecnicoApp());
    expect(find.byType(FtthTecnicoApp), findsOneWidget);
  });
}