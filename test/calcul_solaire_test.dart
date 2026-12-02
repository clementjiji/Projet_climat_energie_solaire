import 'package:flutter_test/flutter_test.dart';
import 'package:projet_climat_energie_solaire/models/ensoleillement_mensuel.dart';
import 'package:projet_climat_energie_solaire/utils/calcul_solaire.dart';

void main() {
  test('15 m² de panneaux donnent 3 kWc', () {
    expect(puissanceDepuisSurface(15), closeTo(3.0, 0.001));
  });

  test('3 kWc à Orléans produisent environ 3019 kWh par an', () {
    List<double> valeurs = [1.074, 1.909, 3.138, 4.5662, 5.341, 5.9023,
                            5.8387, 5.0275, 3.9439, 2.3244, 1.2986, 0.9079];

    List<EnsoleillementMensuel> soleil = [];
    for (int i = 0; i < 12; i++) {
      soleil.add(EnsoleillementMensuel(mois: i + 1, kwhParM2ParJour: valeurs[i]));
    }

    double total = productionAnnuelle(productionMensuelle(3, soleil));

    expect(total, closeTo(3019.15, 0.1));
  });
}