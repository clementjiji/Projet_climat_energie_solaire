import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/lieu.dart';
import '../models/temperature_annuelle.dart';

import '../models/ensoleillement_mensuel.dart';

class PowerService {
  final Map<String, List<EnsoleillementMensuel>> cacheEnsoleillement = {};
  final http.Client client;
  final Map<String, List<TemperatureAnnuelle>> cache = {};
  bool cacheUtilise = false;
  PowerService(this.client);

  Future<List<TemperatureAnnuelle>> recupererTemperatures(Lieu lieu) async {
    int anneeDebut = 1981;
    int anneeFin = DateTime.now().year - 1;

    cacheUtilise = false;

    String cleCache = '${lieu.latitude}_${lieu.longitude}_$anneeFin';

    if (cache.containsKey(cleCache)) {
      cacheUtilise = true;
      return cache[cleCache]!;
    }

    List<TemperatureAnnuelle> temperatures = [];

    final url = Uri.parse(
      'https://power.larc.nasa.gov/api/temporal/monthly/point'
      '?parameters=T2M'
      '&community=RE'
      '&longitude=${lieu.longitude}'
      '&latitude=${lieu.latitude}'
      '&start=$anneeDebut'
      '&end=$anneeFin'
      '&format=JSON',
    );

    final response = await client.get(url);

    if (response.statusCode == 200) {
      Map<String, dynamic> data = jsonDecode(response.body);

      Map<String, dynamic> donnees = data['properties']['parameter']['T2M'];

      for (int annee = anneeDebut; annee <= anneeFin; annee++) {
        String cle = '${annee}13';

        if (donnees[cle] != null && donnees[cle] != -999.0) {
          double temperature = donnees[cle].toDouble();

          TemperatureAnnuelle donnee = TemperatureAnnuelle(
            annee: annee,
            temperature: temperature,
          );

          temperatures.add(donnee);
        }
      }

      if (temperatures.length != anneeFin - anneeDebut + 1) {
        throw Exception('Les données de température sont incomplètes');
      }

      cache[cleCache] = temperatures;

      return temperatures;
    } else {
      throw Exception('Erreur lors de la récupération des températures');
    }
  }

  Future<List<EnsoleillementMensuel>> recupererEnsoleillement(Lieu lieu) async {
    // Récupère le soleil reçu au sol pour chaque mois de l'année (NASA POWER).
    // On regarde d'abord dans le cache. Sinon on interroge l'API avec la position
    // du lieu, puis on lit les 12 valeurs (JAN à DEC) de la réponse. Si la NASA
    // répond mal ou si une valeur manque (-999), on lance une erreur.
    // Reçoit : le lieu, de _chargerEnsoleillement (SolairePage) ou de
    // _chargerDonnees (RentabilitePage).
    // Renvoie : les 12 mois à ces deux fonctions. Ils servent à productionMensuelle.
    cacheUtilise = false;

    String cleCache = '${lieu.latitude}_${lieu.longitude}';

    if (cacheEnsoleillement.containsKey(cleCache)) {
      cacheUtilise = true;
      return cacheEnsoleillement[cleCache]!;
    }

    final url = Uri.parse(
      'https://power.larc.nasa.gov/api/temporal/climatology/point'
      '?parameters=ALLSKY_SFC_SW_DWN'
      '&community=RE'
      '&longitude=${lieu.longitude}'
      '&latitude=${lieu.latitude}'
      '&format=JSON',
    );

    final response = await client.get(url);

    if (response.statusCode != 200) {
      throw Exception('Erreur lors de la récupération de l\'ensoleillement');
    }

    Map<String, dynamic> data = jsonDecode(response.body);
    Map<String, dynamic> donnees =
        data['properties']['parameter']['ALLSKY_SFC_SW_DWN'];

    const moisNasa = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];

    List<EnsoleillementMensuel> ensoleillements = [];

    for (int i = 0; i < 12; i++) {
      var valeur = donnees[moisNasa[i]];

      if (valeur == null || valeur == -999) {
        throw Exception('Les données d\'ensoleillement sont incomplètes');
      }

      ensoleillements.add(
        EnsoleillementMensuel(mois: i + 1, kwhParM2ParJour: valeur.toDouble()),
      );
    }

    cacheEnsoleillement[cleCache] = ensoleillements;

    return ensoleillements;
  }
}
