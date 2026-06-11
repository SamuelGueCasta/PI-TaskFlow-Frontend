// Smoke test básico de TaskFlow.
//
// Verifica que la app arranca correctamente y muestra la pantalla de login.

import 'package:flutter_test/flutter_test.dart';

import 'package:taskflow_app/main.dart';

void main() {
  testWidgets('La app arranca y muestra la pantalla de login',
      (WidgetTester tester) async {
    // Construye la app y dispara un frame.
    await tester.pumpWidget(const TaskFlowApp());

    // La pantalla de login muestra el nombre de la app y el botón de acceso.
    expect(find.text('TaskFlow'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });
}
