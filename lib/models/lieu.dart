/*la classe Lieu est utilisée pour représenter le lieu sélectionné par l'utilisateur. 
Ce modèle est commun aux différents modules de notre application et contient le nom, le nom complet et les coordonnées géographiques.
*/

class Lieu {
  final String nom;
  final String nomComplet;
  final double latitude;
  final double longitude;

  const Lieu({
    required this.nom, //Orléans
    required this.nomComplet, //Orléans, Loiret, France 
    required this.latitude, //47.903
    required this.longitude, //1.909
  });

  // Création d'un lieu à partir de la réponse de Nominatim
  factory Lieu.fromNominatim(Map<String, dynamic> json) {
    String nom = '';
    String nomComplet = json['display_name'];

    if (json['name'] != null) {
      nom = json['name'];
    }

    if (nom.trim().isEmpty) { //si le nom est vide
      nom = nomComplet;
    }

    double latitude = double.parse(json['lat']); //conversion de String en double
    double longitude = double.parse(json['lon']);

    return Lieu( //retour d'un objet Lieu
      nom: nom,
      nomComplet: nomComplet,
      latitude: latitude,
      longitude: longitude,
    );
  }

  // Préparation des données pour sauvegarder un favori avec SharedPreferences
  Map<String, dynamic> toJson() {  //transformation d'un objet Lieu en Map
    return { //clés et valeurs
      'nom': nom,
      'nomComplet': nomComplet,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
// La sauvegarde des favoris est effectuée dans FavorisService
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
