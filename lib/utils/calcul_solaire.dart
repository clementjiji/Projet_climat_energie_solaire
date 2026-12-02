import 'package:projet_climat_energie_solaire/models/ensoleillement_mensuel.dart';
import 'package:projet_climat_energie_solaire/utils/constantes.dart';

double puissanceDepuisSurface(double surfaceM2){
  return surfaceM2 * rendementModule;
}

List<double> productionMensuelle(double puissanceKwc, List<EnsoleillementMensuel> ensoleillements) {
  List<double> resultat = [];

  for (int i = 0; i < 12; i++) {
    double production = puissanceKwc * ensoleillements[i].kwhParM2ParJour * joursParMois[i] * ratioPerformance;
    resultat.add(production);
  }

  return resultat;
}

double productionAnnuelle(List<double> a){
  double total = 0;
  for(int i=0;i<12;i++){
    total = total + a[i];
  }

  return total;
}