//Ce modèle représente un tarif d'électricité avec une puissance souscrite et un prix le kWh.
//la classe stocke simplement les informations du tarif.
class TarifElectricite {
  final int puissanceSouscriteKva;
  final double prixKwhTtc;

  const TarifElectricite({
    required this.puissanceSouscriteKva,
    required this.prixKwhTtc,
  });
}