//Ce fichier regroupe les fonctions de calcul nécessaires au module Feux
import 'dart:math';

import '../models/lieu.dart';

import '../models/detection_feu.dart';

String calculerRectangle(Lieu lieu, double distance) { //Déterminer la zone géographique à transmettre à NASA FIRMS
  if (distance <= 0) {
    throw Exception('La distance doit etre positive');
  }

  double latitude = lieu.latitude;
  double longitude = lieu.longitude;

  double latitudeRadians = latitude * pi / 180;
  //conversion des kilomètres en degrés

  double deltaLatitude = distance / 111;
  //Parce qu'un degré de latitude correspond approximativement à 111 km

  double deltaLongitude = distance / (111 * cos(latitudeRadians));
  //cos parce que la distance représentée par un degré de longitude diminue lorsqu'on se rapproche des pôles.

  double ouest = longitude - deltaLongitude;
  double sud = latitude - deltaLatitude;
  double est = longitude + deltaLongitude;
  double nord = latitude + deltaLatitude;

  if (ouest < -180 || est > 180 || sud < -90 || nord > 90) {
    throw Exception('La zone geographique depasse les limites autorisees');
  }

  String rectangle = '$ouest,$sud,$est,$nord';

  return rectangle; //utilisable pour la requête à NASA FIRMS
}

double calculerIntensiteMaximale(List<DetectionFeu> detections) { //calculer l'intensité maximale des feux détectés dans la zone géographique
  double maximum = 0.0;

  for (DetectionFeu detection in detections) {
    if (detection.frp > maximum) {
      maximum = detection.frp;
    }
  }

  return maximum;
}

Map<DateTime, int> compterDetectionsParJour(List<DetectionFeu> detections) {
  Map<DateTime, int> nombres = {};

  for (DetectionFeu detection in detections) { 
    DateTime jour = DateTime.utc(
      detection.dateHeure.year,
      detection.dateHeure.month,
      detection.dateHeure.day,
    ); //regrouper les détections par jour en utilisant uniquement l'année, le mois et le jour de la date et heure de la détection

    if (nombres.containsKey(jour)) { //si le jour est déjà présent dans la map, on incrémente le compteur
      nombres[jour] = nombres[jour]! + 1;
    } else {
      nombres[jour] = 1;
    }
  }

  return nombres;
}

DateTime? trouverJourPlusActif(List<DetectionFeu> detections) {
  Map<DateTime, int> nombres = compterDetectionsParJour(detections);

  DateTime? jourPlusActif;
  int maximum = 0;

  for (DateTime jour in nombres.keys) {
    int nombre = nombres[jour]!;

    if (nombre > maximum) {
      maximum = nombre;
      jourPlusActif = jour;
    }
  }

  return jourPlusActif;
}
