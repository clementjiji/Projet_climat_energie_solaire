import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/tarif_electricite.dart';

class CreService {
  final http.Client client;
  final Map<int, TarifElectricite> cache = {};
  bool cacheUtilise = false;

  CreService(this.client);

  Future<TarifElectricite> recupererTarifBase({int puissanceKva = 6}) async {
    cacheUtilise = false;

    if (cache.containsKey(puissanceKva)) {
      cacheUtilise = true;
      return cache[puissanceKva]!;
    }

    final url = Uri.parse(
      'https://tabular-api.data.gouv.fr/api/resources/'
      'c13d05e5-9e55-4d03-bf7e-042a2ade7e49/data/'
      '?P_SOUSCRITE__exact=$puissanceKva'
      '&DATE_FIN__isnull',
    );

    final response = await client.get(url);

    if (response.statusCode != 200) {
      throw Exception('Erreur lors de la récupération du tarif');
    }

    Map<String, dynamic> data = jsonDecode(response.body);
    List<dynamic> lignes = data['data'];

    if (lignes.isEmpty) {
      throw Exception('Aucun tarif en vigueur trouvé');
    }

    var prix = lignes[0]['PART_VARIABLE_TTC'];

    TarifElectricite tarif = TarifElectricite(
      puissanceSouscriteKva: puissanceKva,
      prixKwhTtc: prix.toDouble(),
    );

    cache[puissanceKva] = tarif;

    return tarif;
  }
}