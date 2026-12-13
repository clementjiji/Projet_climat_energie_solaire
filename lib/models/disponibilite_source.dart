/*pour représenter les périodes de disponibilité des sources NASA FIRMS
factory fromCsv permet de convertir les données CSV reçues depuis l'API en objets Dart
*/
class DisponibiliteSource {
  final String source; //VIIRS_NOAA20_SP
  final DateTime dateDebut; //2023-01-01
  final DateTime dateFin; //2023-12-31  

  const DisponibiliteSource({
    required this.source,
    required this.dateDebut,
    required this.dateFin,
  });

  factory DisponibiliteSource.fromCsv(List<String> valeurs) {
    String source = valeurs[0];

    DateTime dateDebut = DateTime.parse('${valeurs[1]}T00:00:00Z'); //valeurs[1] contient la date de début

    DateTime dateFin = DateTime.parse('${valeurs[2]}T00:00:00Z');

    return DisponibiliteSource(
      source: source,
      dateDebut: dateDebut,
      dateFin: dateFin,
    );
  }

/* la méthode contientDate pour vérifier si une date appartient à la période disponible. 
le service utilise cette méthode pour sélectionner automatiquement la source adaptée. 
*/
  bool contientDate(DateTime date) { //retourne true si la date est comprise entre dateDebut et dateFin, sinon false
    if (date.isBefore(dateDebut)) {
      return false;
    }

    if (date.isAfter(dateFin)) {
      return false;
    }

    return true;
  }
}
