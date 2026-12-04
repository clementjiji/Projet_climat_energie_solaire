import 'dart:math';

import '../models/lieu.dart';

import '../models/detection_feu.dart';

String calculerRectangle(Lieu lieu, double distance) {
  if (distance <= 0) {
    throw Exception('La distance doit etre positive');
  }

  double latitude = lieu.latitude;
  double longitude = lieu.longitude;

  double latitudeRadians = latitude * pi / 180;

  double deltaLatitude = distance / 111;
  double deltaLongitude = distance / (111 * cos(latitudeRadians));

  double ouest = longitude - deltaLongitude;
  double sud = latitude - deltaLatitude;
  double est = longitude + deltaLongitude;
  double nord = latitude + deltaLatitude;

  if (ouest < -180 || est > 180 || sud < -90 || nord > 90) {
    throw Exception('La zone geographique depasse les limites autorisees');
  }

  String rectangle = '$ouest,$sud,$est,$nord';

  return rectangle;
}

double calculerIntensiteMaximale(List<DetectionFeu> detections) {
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
    );

    if (nombres.containsKey(jour)) {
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
