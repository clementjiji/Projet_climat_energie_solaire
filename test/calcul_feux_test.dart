import 'package:flutter_test/flutter_test.dart';
import 'package:projet_climat_energie_solaire/models/lieu.dart';
import 'package:projet_climat_energie_solaire/utils/calcul_feux.dart';
import 'package:projet_climat_energie_solaire/models/detection_feu.dart';

void main() {
  List<DetectionFeu> detections = [
    DetectionFeu(
      latitude: 44.49,
      longitude: -0.48,
      dateHeure: DateTime.utc(2022, 7, 15, 10),
      frp: 12.0,
      confiance: 'n',
      estJour: true,
      type: 0,
    ),
    DetectionFeu(
      latitude: 44.50,
      longitude: -0.49,
      dateHeure: DateTime.utc(2022, 7, 16, 11),
      frp: 45.0,
      confiance: 'h',
      estJour: true,
      type: 0,
    ),
    DetectionFeu(
      latitude: 44.51,
      longitude: -0.50,
      dateHeure: DateTime.utc(2022, 7, 16, 14),
      frp: 20.0,
      confiance: 'n',
      estJour: true,
      type: 0,
    ),
  ];
  test('Calcul du rectangle a lequateur', () {
    Lieu lieu = const Lieu(
      nom: 'Equateur',
      nomComplet: 'Point de test',
      latitude: 0.0,
      longitude: 0.0,
    );

    String rectangle = calculerRectangle(lieu, 111.0);

    List<String> coordonnees = rectangle.split(',');

    expect(coordonnees.length, 4);
    expect(double.parse(coordonnees[0]), closeTo(-1.0, 0.001));
    expect(double.parse(coordonnees[1]), closeTo(-1.0, 0.001));
    expect(double.parse(coordonnees[2]), closeTo(1.0, 0.001));
    expect(double.parse(coordonnees[3]), closeTo(1.0, 0.001));
  });
  test('Calcul du rectangle a 60 degres de latitude', () {
    Lieu lieu = const Lieu(
      nom: 'Point de test',
      nomComplet: 'Point de test',
      latitude: 60.0,
      longitude: 0.0,
    );

    String rectangle = calculerRectangle(lieu, 111.0);

    List<String> coordonnees = rectangle.split(',');

    expect(double.parse(coordonnees[0]), closeTo(-2.0, 0.001));
    expect(double.parse(coordonnees[1]), closeTo(59.0, 0.001));
    expect(double.parse(coordonnees[2]), closeTo(2.0, 0.001));
    expect(double.parse(coordonnees[3]), closeTo(61.0, 0.001));
  });

  test('Refus dune distance invalide', () {
    Lieu lieu = const Lieu(
      nom: 'Orleans',
      nomComplet: 'Orleans, France',
      latitude: 47.9030936,
      longitude: 1.9085115,
    );

    expect(() => calculerRectangle(lieu, -50.0), throwsException);

    expect(() => calculerRectangle(lieu, 0.0), throwsException);
  });

  test('Refus dun rectangle hors des limites geographiques', () {
    Lieu lieu = const Lieu(
      nom: 'Point de test',
      nomComplet: 'Point proche du pole Nord',
      latitude: 89.9,
      longitude: 0.0,
    );

    expect(() => calculerRectangle(lieu, 50.0), throwsException);
  });

  test('Calcul de l intensite maximale', () {
    double maximum = calculerIntensiteMaximale(detections);

    expect(maximum, 45.0);
  });

  test('Recherche du jour le plus actif', () {
    DateTime? jour = trouverJourPlusActif(detections);

    expect(jour, DateTime.utc(2022, 7, 16));
  });

  test('Statistiques sans detection', () {
    List<DetectionFeu> detectionsVides = [];

    expect(calculerIntensiteMaximale(detectionsVides), 0.0);

    expect(trouverJourPlusActif(detectionsVides), isNull);

    expect(compterDetectionsParJour(detectionsVides), isEmpty);
  });
}
