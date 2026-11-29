class Lieu {
  final String nom;
  final String nomComplet;
  final double latitude;
  final double longitude;

  const Lieu({
    required this.nom,
    required this.nomComplet,
    required this.latitude,
    required this.longitude,
  });

  /// Création d'un lieu à partir de la réponse de Nominatim
  factory Lieu.fromNominatim(Map<String, dynamic> json) {
    String nom = '';
    String nomComplet = json['display_name'];

    if (json['name'] != null) {
      nom = json['name'];
    }

    if (nom.trim().isEmpty) {
      nom = nomComplet;
    }

    double latitude = double.parse(json['lat']);
    double longitude = double.parse(json['lon']);

    return Lieu(
      nom: nom,
      nomComplet: nomComplet,
      latitude: latitude,
      longitude: longitude,
    );
  }

  // Préparation des données pour sauvegarder un favori
  Map<String, dynamic> toJson() {
    return {
      'nom': nom,
      'nomComplet': nomComplet,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  // Récupération d'un lieu sauvegardé
  factory Lieu.fromJson(Map<String, dynamic> json) {
    String nom = json['nom'];
    String nomComplet = json['nomComplet'];
    double latitude = json['latitude'].toDouble();
    double longitude = json['longitude'].toDouble();

    return Lieu(
      nom: nom,
      nomComplet: nomComplet,
      latitude: latitude,
      longitude: longitude,
    );
  }
}
