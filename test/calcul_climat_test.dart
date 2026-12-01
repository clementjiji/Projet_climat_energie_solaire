import 'package:flutter_test/flutter_test.dart';

import 'package:projet_climat_energie_solaire/models/temperature_annuelle.dart';
import 'package:projet_climat_energie_solaire/utils/calcul_climat.dart';

void main() {
  test('Calcul du rechauffement a Orleans', () {
    List<double> valeurs = [
      10.02,
      10.68,
      10.33,
      9.95,
      9.13,
      9.79,
      9.73,
      10.96,
      11.56,
      12.16,
      10.92,
      11.18,
      10.45,
      11.68,
      11.17,
      10.05,
      11.13,
      10.69,
      11.33,
      11.08,
      10.57,
      11.22,
      11.39,
      10.86,
      11.16,
      11.48,
      11.18,
      10.51,
      10.89,
      9.72,
      11.82,
      10.81,
      10.29,
      11.69,
      11.63,
      11.00,
      11.58,
      12.09,
      12.01,
      12.49,
      11.06,
      12.87,
      12.95,
      11.90,
      12.46,
    ];

    List<TemperatureAnnuelle> temperatures = [];

    for (int i = 0; i < valeurs.length; i++) {
      TemperatureAnnuelle donnee = TemperatureAnnuelle(
        annee: 1981 + i,
        temperature: valeurs[i],
      );

      temperatures.add(donnee);
    }

    double resultat = calculerRechauffement(temperatures);

    expect(resultat, closeTo(1.61, 0.001));
  });

  test('Temperatures constantes', () {
    List<TemperatureAnnuelle> temperatures = [];

    for (int annee = 1981; annee <= 2025; annee++) {
      temperatures.add(TemperatureAnnuelle(annee: annee, temperature: 12.0));
    }

    double resultat = calculerRechauffement(temperatures);

    expect(resultat, 0.0);
  });
  test('Calcul dun refroidissement', () {
    List<TemperatureAnnuelle> temperatures = [];

    for (int annee = 1981; annee <= 2000; annee++) {
      double temperature;

      if (annee <= 1990) {
        temperature = 14.0;
      } else {
        temperature = 12.0;
      }

      temperatures.add(
        TemperatureAnnuelle(annee: annee, temperature: temperature),
      );
    }

    double resultat = calculerRechauffement(temperatures);

    expect(resultat, -2.0);
  });

  test('Nombre de temperatures insuffisant', () {
    List<TemperatureAnnuelle> temperatures = [];

    expect(() => calculerRechauffement(temperatures), throwsException);
  });

  test('Conversion de zero Celsius en Fahrenheit', () {
    double resultat = convertirEnFahrenheit(0.0);

    expect(resultat, 32.0);
  });

  test('Conversion dune temperature annuelle', () {
    double resultat = convertirEnFahrenheit(10.02);

    expect(resultat, closeTo(50.036, 0.001));
  });
  test('Conversion dun rechauffement en Fahrenheit', () {
    double resultat = convertirDifferenceEnFahrenheit(1.61);

    expect(resultat, closeTo(2.898, 0.001));
  });

  test('Conversion dun refroidissement en Fahrenheit', () {
    double resultat = convertirDifferenceEnFahrenheit(-2.0);

    expect(resultat, closeTo(-3.6, 0.001));
  });
}
