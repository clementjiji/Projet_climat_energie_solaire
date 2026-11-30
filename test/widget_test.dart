import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:projet_climat_energie_solaire/main.dart';

void main() {
  testWidgets('Verification de la page accueil', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Climat et énergie solaire'), findsOneWidget);

    expect(find.text('Aucun lieu sélectionné'), findsOneWidget);

    expect(find.text('Climat'), findsOneWidget);
    expect(find.text('Solaire'), findsOneWidget);
    expect(find.text('Rentabilité'), findsOneWidget);
    expect(find.text('Feux'), findsOneWidget);
  });
}
