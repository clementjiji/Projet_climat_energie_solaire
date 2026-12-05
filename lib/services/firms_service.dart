import 'package:http/http.dart' as http;

import '../models/lieu.dart';
import '../models/detection_feu.dart';
import '../utils/calcul_feux.dart';

import '../models/disponibilite_source.dart';

class FirmsService {
  final http.Client client;
  final String cleApi;

  FirmsService(this.client, this.cleApi);

  void verifierCleApi() {
    if (cleApi.trim().isEmpty) {
      throw Exception('La cle API NASA FIRMS est manquante');
    }
  }

  Future<List<DetectionFeu>> recupererDetections(
    Lieu lieu,
    double distance,
    DateTime dateDebut,
    int nombreJours,
    String source,
  ) async {
    verifierCleApi();

    if (nombreJours < 1 || nombreJours > 5) {
      throw Exception('Le nombre de jours doit etre compris entre 1 et 5');
    }

    String rectangle = calculerRectangle(lieu, distance);

    String annee = dateDebut.year.toString();
    String mois = dateDebut.month.toString().padLeft(2, '0');
    String jour = dateDebut.day.toString().padLeft(2, '0');

    String date = '$annee-$mois-$jour';

    final url = Uri.parse(
      'https://firms.modaps.eosdis.nasa.gov/api/area/csv/'
      '$cleApi/$source/$rectangle/$nombreJours/$date',
    );

    final response = await client.get(url);

    List<DetectionFeu> detections = [];

    if (response.statusCode == 200) {
      List<String> lignes = response.body.trim().split('\n');

      String entete = lignes[0].trim();

      String enteteAttendue =
          'latitude,longitude,bright_ti4,scan,track,acq_date,acq_time,'
          'satellite,instrument,confidence,version,bright_ti5,frp,daynight';

      if (entete != enteteAttendue && entete != '$enteteAttendue,type') {
        throw Exception('Reponse CSV NASA FIRMS invalide');
      }

      for (int i = 1; i < lignes.length; i++) {
        String ligne = lignes[i].trim();

        if (ligne.isNotEmpty) {
          List<String> valeurs = ligne.split(',');

          if (valeurs.length < 14) {
            throw Exception('Ligne CSV incomplete');
          }

          DetectionFeu detection = DetectionFeu.fromCsv(valeurs);

          detections.add(detection);
        }
      }

      return detections;
    } else {
      throw Exception('Erreur lors de la recuperation des detections');
    }
  }

  Future<List<DetectionFeu>> recupererDetectionsPeriode(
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

    int joursRestants = fin.difference(debut).inDays + 1;

    DateTime dateCourante = debut;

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

      joursRestants = joursRestants - nombreJours;
    }

    return detections;
  }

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

          if (valeurs.length != 3) {
            throw Exception('Ligne CSV de disponibilite invalide');
          }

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

    DateTime fin = DateTime.utc(dateFin.year, dateFin.month, dateFin.day);

    if (fin.isBefore(debut)) {
      throw Exception('La date de fin est invalide');
    }

    List<DisponibiliteSource> disponibilites = await recupererDisponibilites();

    List<DetectionFeu> detections = [];

    DateTime dateCourante = debut;

    while (!dateCourante.isAfter(fin)) {
      DisponibiliteSource? sourceChoisie;

      for (DisponibiliteSource disponibilite in disponibilites) {
        if (disponibilite.contientDate(dateCourante)) {
          if (sourceChoisie == null ||
              disponibilite.source == 'VIIRS_NOAA20_SP') {
            sourceChoisie = disponibilite;
          }
        }
      }

      if (sourceChoisie == null) {
        throw Exception('La periode demandee est indisponible');
      }

      DateTime finPeriode = fin;

      if (sourceChoisie.dateFin.isBefore(fin)) {
        finPeriode = sourceChoisie.dateFin;
      }

      List<DetectionFeu> resultats = await recupererDetectionsPeriode(
        lieu,
        distance,
        dateCourante,
        finPeriode,
        sourceChoisie.source,
      );

      detections.addAll(resultats);

      dateCourante = finPeriode.add(const Duration(days: 1));
    }

    return detections;
  }
}
