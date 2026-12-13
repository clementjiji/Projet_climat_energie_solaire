//Ce modèle permet d'associer chaque mois à son irradiation solaire moyenne quotidienne 
//afin d'utiliser ces données dans les calculs de production photovoltaique.

class EnsoleillementMensuel {
  final int mois; //numéro du mois (1 à 12)
  final double kwhParM2ParJour; //quantité d’énergie reçue par mètre carré par jour en kWh/m²/jour

  const EnsoleillementMensuel({required this.mois, required this.kwhParM2ParJour});
}

/* on n'a pas de fromJson() Parce que la récupération et la conversion des données JSON 
sont directement réalisées dans PowerService, dans la méthode recupererEnsoleillement() */