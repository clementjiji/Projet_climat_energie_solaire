import 'package:flutter_test/flutter_test.dart';
import 'package:projet_climat_energie_solaire/models/detection_feu.dart';

void main() {
  test('Conversion dune detection CSV', () {
    String ligne =
        '44.49651,-0.4897,338.52,0.56,0.51,2022-07-15,120,N,VIIRS,n,2,298.28,30.9,N,0';

    List<String> valeurs = ligne.split(',');

    DetectionFeu detection = DetectionFeu.fromCsv(valeurs);

    expect(detection.latitude, 44.49651);
    expect(detection.longitude, -0.4897);
    expect(detection.dateHeure, DateTime.utc(2022, 7, 15, 1, 20));
    expect(detection.frp, 30.9);
    expect(detection.confiance, 'n');
    expect(detection.estJour, false);
    expect(detection.type, 0);
  });

  test('Conversion dune detection pendant la journee', () {
    String ligne =
        '44.49651,-0.4897,338.52,0.56,0.51,2022-07-15,1310,N,VIIRS,h,2,298.28,30.9,D,0';

    List<String> valeurs = ligne.split(',');

    DetectionFeu detection = DetectionFeu.fromCsv(valeurs);

    expect(detection.estJour, true);
    expect(detection.confiance, 'h');
    expect(detection.dateHeure, DateTime.utc(2022, 7, 15, 13, 10));
  });

  test('Conversion dune detection sans type', () {
    String ligne =
        '44.49651,-0.4897,338.52,0.56,0.51,2022-07-15,120,N,VIIRS,n,2,298.28,30.9,N';

    List<String> valeurs = ligne.split(',');

    DetectionFeu detection = DetectionFeu.fromCsv(valeurs);

    expect(detection.type, isNull);
  });

  test('Conversion dune heure avec un seul chiffre', () {
    String ligne =
        '44.49651,-0.4897,338.52,0.56,0.51,2022-07-15,5,N,VIIRS,n,2,298.28,30.9,N,0';

    List<String> valeurs = ligne.split(',');

    DetectionFeu detection = DetectionFeu.fromCsv(valeurs);

    expect(detection.dateHeure, DateTime.utc(2022, 7, 15, 0, 5));
  });
}
