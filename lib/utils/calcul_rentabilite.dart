import 'dart:math';

import 'constantes.dart';

double prixInstallationReference(double puissanceKwc) {
  return puissanceKwc * prixInstallationParKwc;
}

List<double> gainsAnnuels({
  required double productionAnnuelle,
  required double prixKwh,
  required double tauxAutoconsommation,
  double tarifRachat = tarifRachatSurplus,
  double hausseAnnuellePrix = 0,
  double degradation = degradationAnnuelle,
  int duree = dureeEtudeAnnees,
}) {
  List<double> gains = [];

  for (int annee = 0; annee < duree; annee++) {
    double production = productionAnnuelle * pow(1 - degradation, annee).toDouble();
    double prix = prixKwh * pow(1 + hausseAnnuellePrix, annee).toDouble();

    double economie = production * tauxAutoconsommation * prix;
    double vente = production * (1 - tauxAutoconsommation) * tarifRachat;

    gains.add(economie + vente);
  }

  return gains;
}

List<double> gainsCumules(List<double> gains) {
  List<double> cumules = [];
  double total = 0;

  for (double gain in gains) {
    total = total + gain;
    cumules.add(total);
  }

  return cumules;
}

double? tempsDeRetour(List<double> gains, double coutInstallation) {
  double cumul = 0;

  for (int i = 0; i < gains.length; i++) {
    if (cumul + gains[i] >= coutInstallation) {
      return i + (coutInstallation - cumul) / gains[i];
    }
    cumul = cumul + gains[i];
  }

  return null;
}