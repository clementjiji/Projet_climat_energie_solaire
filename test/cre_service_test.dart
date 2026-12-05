import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:projet_climat_energie_solaire/models/tarif_electricite.dart';
import 'package:projet_climat_energie_solaire/services/cre_service.dart';

void main() {
  String reponseJson = jsonEncode({
    'data': [
      {
        '__id': 112,
        'DATE_DEBUT': '2026-01-08',
        'DATE_FIN': null,
        'P_SOUSCRITE': 6,
        'PART_FIXE_HT': 143.28,
        'PART_FIXE_TTC': 190.81,
        'PART_VARIABLE_HT': 0.1361,
        'PART_VARIABLE_TTC': 0.2001,
      },
    ],
    'meta': {'page': 1, 'page_size': 20, 'total': 1},
  });

  test('Lecture du tarif Base en vigueur', () async {
    final client = MockClient((request) async {
      return http.Response(reponseJson, 200);
    });
    CreService service = CreService(client);

    TarifElectricite tarif = await service.recupererTarifBase();

    expect(tarif.puissanceSouscriteKva, 6);
    expect(tarif.prixKwhTtc, 0.2001);
    expect(service.cacheUtilise, false);
  });

  test('La requête demande la bonne puissance et le tarif sans date de fin', () async {
    Uri? urlDemandee;
    final client = MockClient((request) async {
      urlDemandee = request.url;
      return http.Response(reponseJson, 200);
    });
    CreService service = CreService(client);

    await service.recupererTarifBase(puissanceKva: 9);

    expect(urlDemandee!.host, 'tabular-api.data.gouv.fr');
    expect(urlDemandee!.queryParameters['P_SOUSCRITE__exact'], '9');
    expect(urlDemandee!.queryParameters.containsKey('DATE_FIN__isnull'), true);
  });

  test('Erreur HTTP', () async {
    final client = MockClient((request) async {
      return http.Response('Erreur serveur', 500);
    });
    CreService service = CreService(client);

    await expectLater(service.recupererTarifBase(), throwsException);
  });

  test('Aucun tarif en vigueur', () async {
    final client = MockClient((request) async {
      return http.Response(jsonEncode({'data': []}), 200);
    });
    CreService service = CreService(client);

    await expectLater(service.recupererTarifBase(), throwsException);
    expect(service.cache.isEmpty, true);
  });

  test('Cache', () async {
    int nombreAppels = 0;
    final client = MockClient((request) async {
      nombreAppels++;
      return http.Response(reponseJson, 200);
    });
    CreService service = CreService(client);

    await service.recupererTarifBase();
    await service.recupererTarifBase();

    expect(nombreAppels, 1);
    expect(service.cacheUtilise, true);
  });
}
