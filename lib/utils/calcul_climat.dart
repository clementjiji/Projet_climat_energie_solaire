// Ce fichier contient les fonctions de calcul liées au climat

import '../models/temperature_annuelle.dart';

double calculerRechauffement(List<TemperatureAnnuelle> temperatures) {
  if (temperatures.length < 20) { //on a besoin d'au moins 20 années de données pour comparer les 10 premières années avec les 10 dernières années
    throw Exception('Nombre de temperatures insuffisant');
  }

  double sommeDebut = 0; //somme des températures des 10 premières années
  double sommeFin = 0; //somme des températures des 10 dernières années

  for (int i = 0; i < 10; i++) {
    sommeDebut = sommeDebut + temperatures[i].temperature;
  }//calcul de la somme des températures des 10 premières années

  for (int i = temperatures.length - 10; i < temperatures.length; i++) {
    sommeFin = sommeFin + temperatures[i].temperature;
  } //calcul de la somme des températures des 10 dernières années

  double moyenneDebut = sommeDebut / 10;
  double moyenneFin = sommeFin / 10;

  double rechauffement = moyenneFin - moyenneDebut;

  return rechauffement;
}

double convertirEnFahrenheit(double temperature) {
  return temperature * 1.8 + 32;
}//conversion de celsius en fahrenheit

double convertirDifferenceEnFahrenheit(double difference) {
  return difference * 1.8;
} //conversion d'un écart de température
