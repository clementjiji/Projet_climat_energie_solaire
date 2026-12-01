import '../models/temperature_annuelle.dart';

double calculerRechauffement(List<TemperatureAnnuelle> temperatures) {
  if (temperatures.length < 20) {
    throw Exception('Nombre de temperatures insuffisant');
  }

  double sommeDebut = 0;
  double sommeFin = 0;

  for (int i = 0; i < 10; i++) {
    sommeDebut = sommeDebut + temperatures[i].temperature;
  }

  for (int i = temperatures.length - 10; i < temperatures.length; i++) {
    sommeFin = sommeFin + temperatures[i].temperature;
  }

  double moyenneDebut = sommeDebut / 10;
  double moyenneFin = sommeFin / 10;

  double rechauffement = moyenneFin - moyenneDebut;

  return rechauffement;
}

double convertirEnFahrenheit(double temperature) {
  return temperature * 1.8 + 32;
}

double convertirDifferenceEnFahrenheit(double difference) {
  return difference * 1.8;
}
