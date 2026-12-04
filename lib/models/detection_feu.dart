class DetectionFeu {
  final double latitude;
  final double longitude;
  final DateTime dateHeure;
  final double frp;
  final String confiance;
  final bool estJour;
  final int? type;

  const DetectionFeu({
    required this.latitude,
    required this.longitude,
    required this.dateHeure,
    required this.frp,
    required this.confiance,
    required this.estJour,
    required this.type,
  });

  factory DetectionFeu.fromCsv(List<String> valeurs) {
    double latitude = double.parse(valeurs[0]);
    double longitude = double.parse(valeurs[1]);

    String date = valeurs[5];
    String heure = valeurs[6];

    heure = heure.padLeft(4, '0');

    String heures = heure.substring(0, 2);
    String minutes = heure.substring(2, 4);

    String dateComplete = '${date}T$heures:$minutes:00Z';
    DateTime dateHeure = DateTime.parse(dateComplete);

    double frp = double.parse(valeurs[12]);
    String confiance = valeurs[9];

    bool estJour = false;

    if (valeurs[13] == 'D') {
      estJour = true;
    }

    int? type;

    if (valeurs.length > 14) {
      type = int.tryParse(valeurs[14]);
    }

    return DetectionFeu(
      latitude: latitude,
      longitude: longitude,
      dateHeure: dateHeure,
      frp: frp,
      confiance: confiance,
      estJour: estJour,
      type: type,
    );
  }
}
