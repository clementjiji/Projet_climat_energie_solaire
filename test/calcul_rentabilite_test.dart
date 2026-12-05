import 'package:flutter_test/flutter_test.dart';
import 'package:projet_climat_energie_solaire/utils/calcul_rentabilite.dart';

void main() {
  test('3 kWc coûtent 7500 €', () {
    expect(prixInstallationReference(3), 7500);
  });

  test('Tout autoconsommé : on économise le prix du kWh', () {
    List<double> gains = gainsAnnuels(
      productionAnnuelle: 1000,
      prixKwh: 0.20,
      tauxAutoconsommation: 1.0,
      degradation: 0,
      duree: 3,
    );
    expect(gains.length, 3);
    expect(gains[0], closeTo(200, 0.001));
  });

  test('Tout revendu : on touche le tarif de rachat', () {
    List<double> gains = gainsAnnuels(
      productionAnnuelle: 1000,
      prixKwh: 0.20,
      tauxAutoconsommation: 0.0,
      tarifRachat: 0.011,
      degradation: 0,
      duree: 1,
    );
    expect(gains[0], closeTo(11, 0.001));
  });

  test('Les panneaux perdent 0,5 % par an', () {
    List<double> gains = gainsAnnuels(
      productionAnnuelle: 1000,
      prixKwh: 0.20,
      tauxAutoconsommation: 1.0,
      degradation: 0.005,
      duree: 2,
    );
    expect(gains[1], closeTo(199, 0.001));
  });

  test('Les gains cumulés s\'additionnent', () {
    expect(gainsCumules([100, 200, 300]), [100, 300, 600]);
  });

  test('Temps de retour : 7500 € avec 1000 € par an donnent 7,5 ans', () {
    List<double> gains = List.filled(25, 1000.0);
    expect(tempsDeRetour(gains, 7500), closeTo(7.5, 0.001));
  });

  test('Jamais rentable sur la durée : null', () {
    List<double> gains = List.filled(25, 100.0);
    expect(tempsDeRetour(gains, 7500), isNull);
  });
}