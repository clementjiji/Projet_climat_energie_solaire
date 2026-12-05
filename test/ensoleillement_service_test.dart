import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:projet_climat_energie_solaire/models/ensoleillement_mensuel.dart';
import 'package:projet_climat_energie_solaire/models/lieu.dart';
import 'package:projet_climat_energie_solaire/services/power_service.dart';

void main() {
  const Lieu orleans = Lieu(
    nom: 'Orléans',
    nomComplet: 'Orléans, France',
    latitude: 47.9030936,
    longitude: 1.9085115,
  );

  String reponseJson = jsonEncode({
    'properties': {
      'parameter': {
        'ALLSKY_SFC_SW_DWN': {
          'JAN': 1.074, 'FEB': 1.909, 'MAR': 3.138, 'APR': 4.5662,
          'MAY': 5.341, 'JUN': 5.9023, 'JUL': 5.8387, 'AUG': 5.0275,
          'SEP': 3.9439, 'OCT': 2.3244, 'NOV': 1.2986, 'DEC': 0.9079,
          'ANN': 3.4457,
        },
      },
    },
  });

  test('Lecture des 12 mois d\'ensoleillement', () async {
    final client = MockClient((request) async {
      return http.Response(reponseJson, 200);
    });
    PowerService service = PowerService(client);

    List<EnsoleillementMensuel> ensoleillement =
        await service.recupererEnsoleillement(orleans);

    expect(ensoleillement.length, 12);
    expect(ensoleillement.first.mois, 1);
    expect(ensoleillement.first.kwhParM2ParJour, 1.074);
    expect(ensoleillement.last.mois, 12);
    expect(ensoleillement.last.kwhParM2ParJour, 0.9079);
    expect(service.cacheUtilise, false);
  });

  test('Erreur HTTP', () async {
    final client = MockClient((request) async {
      return http.Response('Erreur serveur', 500);
    });
    PowerService service = PowerService(client);

    await expectLater(service.recupererEnsoleillement(orleans), throwsException);
  });

  test('Donnée manquante', () async {
    String reponseIncomplete = jsonEncode({
      'properties': {
        'parameter': {
          'ALLSKY_SFC_SW_DWN': {'JAN': 1.074, 'FEB': -999.0},
        },
      },
    });
    final client = MockClient((request) async {
      return http.Response(reponseIncomplete, 200);
    });
    PowerService service = PowerService(client);

    await expectLater(service.recupererEnsoleillement(orleans), throwsException);
    expect(service.cacheEnsoleillement.isEmpty, true);
  });

  test('Cache', () async {
    int nombreAppels = 0;
    final client = MockClient((request) async {
      nombreAppels++;
      return http.Response(reponseJson, 200);
    });
    PowerService service = PowerService(client);

    await service.recupererEnsoleillement(orleans);
    await service.recupererEnsoleillement(orleans);

    expect(nombreAppels, 1);
    expect(service.cacheUtilise, true);
  });
}