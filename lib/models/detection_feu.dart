/* la classe DetectionFeu pour représenter une détection retournée par NASA FIRMS. 
Comme l'API retourne des données au format CSV, le constructeur factory fromCsv qui récupère les informations utiles et les convertit dans les bons types Dart.
cette classe est placée dans models parce qu'elle représente les données.
*/
class DetectionFeu {
  final double latitude;
  final double longitude;
  final DateTime dateHeure;
  final double frp;
  final String confiance;
  final bool estJour;
  final int? type; //certains types de détection n'ont pas de type associé, donc on utilise int? pour indiquer que ce champ peut être nul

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

    heure = heure.padLeft(4, '0'); //pour ajouter des zéros à gauche si l'heure est inférieure à 4 caractères (ex: 930 devient 0930)

    String heures = heure.substring(0, 2); //pour récupérer les deux premiers caractères de l'heure (ex: 0930 devient 09)
    String minutes = heure.substring(2, 4); //pour récupérer les deux derniers caractères de l'heure (ex: 0930 devient 30)

    String dateComplete = '${date}T$heures:$minutes:00Z'; //pour créer une date complète au format ISO 8601 (ex: 2023-03-15T09:30:00Z) Z=UTC
    DateTime dateHeure = DateTime.parse(dateComplete); //pour convertir la date complète en objet DateTime

    double frp = double.parse(valeurs[12]); //frp = Fire Radiative Power, une mesure de l'intensité du feu en mégawatts
    String confiance = valeurs[9]; //confiance = confidence, une mesure de la fiabilité de la détection (ex: low, nominal, high)

    bool estJour = false;

    if (valeurs[13] == 'D') { //NASA FIRMS utilise D pour Day et N pour Night
      estJour = true;
    }

    int? type;
    /*Les données SP et NRT sont toutes les deux au format CSV, mais comme la colonne type est absente dans les données NRT, 
    on vérifie son existence avant de récupérer sa valeur, sinon type reste null.*/
    if (valeurs.length > 14) {
      type = int.tryParse(valeurs[14]); //type = type de détection (ex: 0=MODIS, 1=VIIRS)
    } //le type n'est pas toujours présent , si la longueur des valeurs = 14 => type indisponible, 
    //sinon il est dipo et on le convertit en int avec tryParse pour éviter une exception si la valeur n'est pas un entier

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
