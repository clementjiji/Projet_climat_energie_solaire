//Ce fichier contient les fonctions de calcul permettant d'estimer la production électrique d'une installation photovoltaïque.
import 'package:projet_climat_energie_solaire/models/ensoleillement_mensuel.dart';
import 'package:projet_climat_energie_solaire/utils/constantes.dart';

double puissanceDepuisSurface(double surfaceM2){
  // Transforme une surface de panneaux (m²) en puissance (kWc).
  // On multiplie la surface par le rendement des panneaux (0,20) :
  // 1 m² de panneau donne environ 0,2 kWc. Exemple : 15 m² donnent 3 kWc.
  // Reçoit : la surface tapée dans le champ Surface de SolairePage (build).
  // Renvoie : la puissance à SolairePage, qui la donne à productionMensuelle.
  return surfaceM2 * rendementModule;
}

List<double> productionMensuelle(double puissanceKwc, List<EnsoleillementMensuel> ensoleillements) {
  // Calcule la production de chaque mois en kWh (12 valeurs).
  // Pour chaque mois, on multiplie la puissance par le soleil reçu en un jour,
  // par le nombre de jours du mois et par le ratio de performance, qui enlève
  // les pertes (chaleur, câbles, onduleur).
  // Reçoit : la puissance choisie dans la page et les 12 mois de soleil
  // venant de recupererEnsoleillement (PowerService).
  // Renvoie : la liste à productionAnnuelle et au graphique de SolairePage.
  List<double> resultat = [];

  for (int i = 0; i < 12; i++) {
    double production = puissanceKwc * ensoleillements[i].kwhParM2ParJour * joursParMois[i] * ratioPerformance;
    resultat.add(production);
  }

  return resultat;
}

double productionAnnuelle(List<double> a){
  // Calcule la production d'une année entière en kWh.
  // On part de zéro, on parcourt les 12 mois et on ajoute la production
  // de chaque mois au total.
  // Reçoit : la liste renvoyée par productionMensuelle.
  // Renvoie : le total à SolairePage (affichage) et à RentabilitePage,
  // qui le donne à gainsAnnuels.
  double total = 0;
  for(int i=0;i<12;i++){
    total = total + a[i];
  }

  return total;
}