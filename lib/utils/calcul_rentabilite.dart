//Ce fichier contient les fonctions de calcul permettant d'estimer la rentabilité d'une installation photovoltaïque.

import 'dart:math';

import 'constantes.dart';

double prixInstallationReference(double puissanceKwc) {
  // Donne le prix de référence d'une installation, en euros.
  // On multiplie la puissance par le prix moyen d'un kWc (2 500 € en 2026).
  // C'est une valeur de départ : l'utilisateur peut la remplacer par le
  // montant de son propre devis.
  // Reçoit : la puissance tapée dans RentabilitePage (initState et champ Puissance).
  // Renvoie : le prix à RentabilitePage, qui le met dans le champ du devis.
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
  // Calcule le gain en euros de chaque année (25 valeurs).
  // Chaque année, la production baisse un peu (usure des panneaux) et le prix
  // du kWh peut monter. Le gain est la somme de deux parties : ce qu'on
  // économise sur l'électricité consommée soi-même, et ce qu'on touche en
  // revendant le reste au tarif de rachat.
  // Reçoit : la production venant de productionAnnuelle, le prix du kWh venant
  // de recupererTarifBase (CreService) et les réglages des curseurs de la page.
  // Renvoie : la liste à tempsDeRetour, à gainsCumules et à RentabilitePage
  // (gain de la première année).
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
  // Calcule le total gagné depuis le début, année après année.
  // On garde un total, on lui ajoute le gain de chaque année et on note ce
  // total à chaque fois. Exemple : [100, 200, 300] donne [100, 300, 600].
  // Reçoit : la liste renvoyée par gainsAnnuels.
  // Renvoie : la liste au graphique de RentabilitePage (_construireGraphique).
  List<double> cumules = [];
  double total = 0;

  for (double gain in gains) {
    total = total + gain;
    cumules.add(total);
  }

  return cumules;
}

double? tempsDeRetour(List<double> gains, double coutInstallation) {
  // Cherche au bout de combien d'années les gains remboursent l'installation.
  // On additionne les gains année après année. Dès que le total atteint le
  // coût, on renvoie le nombre d'années, en comptant la partie de l'année en
  // cours (exemple : 7,5 ans). Si le coût n'est jamais atteint, on renvoie null.
  // Reçoit : la liste renvoyée par gainsAnnuels et le coût tapé dans la page.
  // Renvoie : le nombre d'années (ou null) à RentabilitePage (build).
  double cumul = 0;

  for (int i = 0; i < gains.length; i++) {
    if (cumul + gains[i] >= coutInstallation) {
      return i + (coutInstallation - cumul) / gains[i];
    }
    cumul = cumul + gains[i];
  }

  return null;
}