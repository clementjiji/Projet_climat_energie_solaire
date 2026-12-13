//Ce fichier permet de communiquer avec l'API NASA FIRMS pour récupérer les détections de feux
import 'package:http/http.dart' as http;

import '../models/lieu.dart';
import '../models/detection_feu.dart';
import '../utils/calcul_feux.dart';

import '../models/disponibilite_source.dart';

class FirmsService {
  final http.Client client; //client HTTP pour effectuer les requetes
  final String cleApi; //clé API pour accéder aux données de NASA FIRMS

  FirmsService(this.client, this.cleApi);

  void verifierCleApi() {
    if (cleApi.trim().isEmpty) {
      throw Exception('La cle API NASA FIRMS est manquante');
    }
  }

  /// Recupere les detections de feux pour un lieu, une distance, une date de debut, un nombre de jours et une source donnee
  Future<List<DetectionFeu>> recupererDetections(
    Lieu lieu,
    double distance,
    DateTime dateDebut,
    int nombreJours,
    String source, //VIIRS_NOAA20_SP ou VIIRS_NOAA20_NRT
  ) async { //async car cette fonction effectue une requete HTTP et retourne un Future
    verifierCleApi();

    if (nombreJours < 1 || nombreJours > 5) {
      throw Exception('Le nombre de jours doit etre compris entre 1 et 5');
    } //l'API NASA FIRMS ne permet de recuperer que 5 jours de donnees maximum

    String rectangle = calculerRectangle(lieu, distance);
    //elle peut retourner : -1.215, 44.390, 0.055, 45.290 correspondant respectivement à la longitude minimale, latitude minimale, longitude maximale et latitude maximale du rectangle englobant le lieu et la distance

    //l'api attend la date au format YYYY-MM-DD, donc on doit formatter la date de debut pour l'envoyer dans l'url 
    String annee = dateDebut.year.toString();
    String mois = dateDebut.month.toString().padLeft(2, '0'); //padLeft pour ajouter un 0 devant le mois si nécessaire (ex: 01, 02, ..., 12)
    String jour = dateDebut.day.toString().padLeft(2, '0');

    String date = '$annee-$mois-$jour';

    final url = Uri.parse(
      'https://firms.modaps.eosdis.nasa.gov/api/area/csv/'
      '$cleApi/$source/$rectangle/$nombreJours/$date',
    );

    final response = await client.get(url);

    List<DetectionFeu> detections = [];

    if (response.statusCode == 200) {
      List<String> lignes = response.body.trim().split('\n'); //sépare la réponse CSV en lignes

      String entete = lignes[0].trim(); //la première ligne contient l'entête du CSV (noms des colonnes)

      String enteteAttendue =
          'latitude,longitude,bright_ti4,scan,track,acq_date,acq_time,'
          'satellite,instrument,confidence,version,bright_ti5,frp,daynight';

      if (entete != enteteAttendue && entete != '$enteteAttendue,type') { //NRT (14 colonnes sans type) et SP (15 colonnes avec type)
        throw Exception('Reponse CSV NASA FIRMS invalide');
      }

      for (int i = 1; i < lignes.length; i++) {
        String ligne = lignes[i].trim(); //on ignore la première ligne i=0 qui contient l'entête

        if (ligne.isNotEmpty) {
          List<String> valeurs = ligne.split(','); //sépare les valeurs de la ligne pardes virgules

          if (valeurs.length < 14) {
            throw Exception('Ligne CSV incomplete');
          }

          DetectionFeu detection = DetectionFeu.fromCsv(valeurs); 
          //on appelle le constructeur fromCsv de la classe DetectionFeu pour créer un objet DetectionFeu à partir des valeurs du CSV

          detections.add(detection); //on ajoute la détection à la liste des détections
        }
      }

      return detections;
    } else {
      throw Exception('Erreur lors de la recuperation des detections');
    }
  }

  Future<List<DetectionFeu>> recupererDetectionsPeriode(
    //si l'utilisateur veut récupérer des données sur une période plus longue que 5 jours, on va découper la période en plusieurs périodes de 5 jours maximum et appeler la fonction recupererDetections pour chaque période
    Lieu lieu,
    double distance,
    DateTime dateDebut,
    DateTime dateFin,
    String source,
  ) async {
    DateTime debut = DateTime.utc(
      dateDebut.year,
      dateDebut.month,
      dateDebut.day,
    );

    DateTime fin = DateTime.utc(dateFin.year, dateFin.month, dateFin.day);

    if (fin.isBefore(debut)) {
      throw Exception('La date de fin est invalide');
    }

    List<DetectionFeu> detections = [];

    // Calcul du nombre de jours restants
    int joursRestants = fin.difference(debut).inDays + 1;

    DateTime dateCourante = debut;

    //découper la période
    while (joursRestants > 0) {
      int nombreJours = 5;

      if (joursRestants < 5) {
        nombreJours = joursRestants;
      }

      List<DetectionFeu> resultats = await recupererDetections(
        lieu,
        distance,
        dateCourante,
        nombreJours,
        source,
      );

      detections.addAll(resultats);

      dateCourante = dateCourante.add(Duration(days: nombreJours));
      // Met à jour le nombre de jours restants

      joursRestants = joursRestants - nombreJours;
    }

    return detections;
  }

  /// Recupere les disponibilites des sources de données (VIIRS_NOAA20_SP et VIIRS_NOAA20_NRT) pour la NASA FIRMS
  Future<List<DisponibiliteSource>> recupererDisponibilites() async {
    verifierCleApi();

    final url = Uri.parse(
      'https://firms.modaps.eosdis.nasa.gov/api/data_availability/csv/'
      '$cleApi/ALL',
    );

    final response = await client.get(url);

    List<DisponibiliteSource> disponibilites = [];

    if (response.statusCode == 200) {
      List<String> lignes = response.body.trim().split('\n');

      String entete = lignes[0].trim();

      if (entete != 'data_id,min_date,max_date') {
        throw Exception('Reponse CSV de disponibilite invalide');
      }

      for (int i = 1; i < lignes.length; i++) {
        String ligne = lignes[i].trim();

        if (ligne.isNotEmpty) {
          List<String> valeurs = ligne.split(',');

          if (valeurs.length != 3) { //car elle contient 3 colonnes : data_id,min_date,max_date
            throw Exception('Ligne CSV de disponibilite invalide');
          }

          // On ne garde que les sources VIIRS_NOAA20_SP et VIIRS_NOAA20_NRT
          if (valeurs[0] == 'VIIRS_NOAA20_SP' ||
              valeurs[0] == 'VIIRS_NOAA20_NRT') {
            DisponibiliteSource disponibilite = DisponibiliteSource.fromCsv(
              valeurs,
            );

            disponibilites.add(disponibilite);
          }
        }
      }

      if (disponibilites.isEmpty) {
        throw Exception('Aucune source NOAA-20 disponible');
      }

      return disponibilites;
    } else {
      throw Exception('Erreur lors de la recuperation des disponibilites');
    }
  }

  Future<List<DetectionFeu>> recupererDetectionsAutomatiquement(
    //cette méthode combine les méthodes précédentes pour récupérer automatiquement les détections de feux sur une période donnée, en choisissant la source disponible la plus récente

    Lieu lieu,
    double distance,
    DateTime dateDebut,
    DateTime dateFin,
  ) async {
    DateTime debut = DateTime.utc(
      dateDebut.year,
      dateDebut.month,
      dateDebut.day,
    );

    // On ne garde que la date (sans l'heure) pour la date de fin
    DateTime fin = DateTime.utc(dateFin.year, dateFin.month, dateFin.day);

    if (fin.isBefore(debut)) {
      throw Exception('La date de fin est invalide');
    }

    //récupérer les périodes disponibles directement depuis l'api
    List<DisponibiliteSource> disponibilites = await recupererDisponibilites();

    List<DetectionFeu> detections = [];

    DateTime dateCourante = debut;

    while (!dateCourante.isAfter(fin)) { //tant que la date courante n'est pas après la date de fin, on continue à récupérer les détections
      DisponibiliteSource? sourceChoisie; //on va choisir la source disponible la plus récente pour la date courante

      for (DisponibiliteSource disponibilite in disponibilites) {
        if (disponibilite.contientDate(dateCourante)) { //on vérifie si la source contient la date courante
          if (sourceChoisie == null ||
              disponibilite.source == 'VIIRS_NOAA20_SP') {
            sourceChoisie = disponibilite; //on choisit la source SP si elle est disponible (car les données SP bénéficient d'un traitement standard plutôt que rapide), 
            //sinon on prend la source NRT
          }
        }
      }

      if (sourceChoisie == null) { //Si aucune source ne couvre la date
        throw Exception('La periode demandee est indisponible');
      }

      DateTime finPeriode = fin;

      // On ne peut pas dépasser la date de fin de la source choisie
      if (sourceChoisie.dateFin.isBefore(fin)) {
        finPeriode = sourceChoisie.dateFin;
      }

      //récupérer les détections pour la période choisie
      List<DetectionFeu> resultats = await recupererDetectionsPeriode(
        lieu,
        distance,
        dateCourante,
        finPeriode,
        sourceChoisie.source,
      );

      detections.addAll(resultats);

      //Nous avançons d'une journée après la fin de la période traitée pour éviter de récupérer deux fois la même journée
      dateCourante = finPeriode.add(const Duration(days: 1));
    }

    return detections;
  }
}
