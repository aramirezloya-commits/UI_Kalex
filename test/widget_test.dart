import 'package:flutter_test/flutter_test.dart';
import 'package:kalex_ruta/app.dart';

void main() {
  testWidgets('Muestra pantalla inicial de KALEX RUTA', (WidgetTester tester) async {
    await tester.pumpWidget(const KalexRutaApp());

    expect(find.text('KALEX RUTA'), findsOneWidget);
  });
}
