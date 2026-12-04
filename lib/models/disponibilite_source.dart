class DisponibiliteSource {
  final String source;
  final DateTime dateDebut;
  final DateTime dateFin;

  const DisponibiliteSource({
    required this.source,
    required this.dateDebut,
    required this.dateFin,
  });

  factory DisponibiliteSource.fromCsv(List<String> valeurs) {
    String source = valeurs[0];

    DateTime dateDebut = DateTime.parse('${valeurs[1]}T00:00:00Z');

    DateTime dateFin = DateTime.parse('${valeurs[2]}T00:00:00Z');

    return DisponibiliteSource(
      source: source,
      dateDebut: dateDebut,
      dateFin: dateFin,
    );
  }

  bool contientDate(DateTime date) {
    if (date.isBefore(dateDebut)) {
      return false;
    }

    if (date.isAfter(dateFin)) {
      return false;
    }

    return true;
  }
}
