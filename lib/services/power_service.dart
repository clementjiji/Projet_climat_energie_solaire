import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/lieu.dart';
import '../models/temperature_annuelle.dart';

class PowerService {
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
}
