import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:projet_climat_energie_solaire/models/lieu.dart';
import 'package:projet_climat_energie_solaire/models/temperature_annuelle.dart';
import 'package:projet_climat_energie_solaire/services/power_service.dart';

void main() {
  const Lieu orleans = Lieu(
    nom: 'Orléans',
    nomComplet: 'Orléans, France',
    latitude: 47.9030936,
    longitude: 1.9085115,
  );

  int anneeFin = DateTime.now().year - 1;

  Map<String, double> donnees = {};

  for (int annee = 1981; annee <= anneeFin; annee++) {
    donnees['${annee}13'] = 12.0;
  }

  String reponseJson = jsonEncode({
    'properties': {
      'parameter': {'T2M': donnees},
    },
  });

  test('Recuperation des temperatures annuelles', () async {
    final client = MockClient((request) async {
      return http.Response(reponseJson, 200);
    });

    PowerService service = PowerService(client);

    List<TemperatureAnnuelle> temperatures = await service
        .recupererTemperatures(orleans);

    expect(temperatures.length, anneeFin - 1981 + 1);
    expect(temperatures.first.annee, 1981);
    expect(temperatures.last.annee, anneeFin);
    expect(temperatures.first.temperature, 12.0);
    expect(service.cacheUtilise, false);
  });

  test('Gestion dune erreur HTTP', () async {
    final client = MockClient((request) async {
      return http.Response('Erreur serveur', 500);
    });

    PowerService service = PowerService(client);

    await expectLater(service.recupererTemperatures(orleans), throwsException);
  });

  test('Gestion des donnees manquantes', () async {
    String reponseIncomplete = jsonEncode({
      'properties': {
        'parameter': {
          'T2M': {'198113': 10.02, '198213': -999.0},
        },
      },
    });

    final client = MockClient((request) async {
      return http.Response(reponseIncomplete, 200);
    });

    PowerService service = PowerService(client);

    await expectLater(service.recupererTemperatures(orleans), throwsException);

    expect(service.cache.isEmpty, true);
  });

  test('Utilisation du cache', () async {
    int nombreRequetes = 0;

    final client = MockClient((request) async {
      nombreRequetes++;
      return http.Response(reponseJson, 200);
    });

    PowerService service = PowerService(client);

    await service.recupererTemperatures(orleans);

    expect(service.cacheUtilise, false);
    expect(nombreRequetes, 1);

    await service.recupererTemperatures(orleans);

    expect(service.cacheUtilise, true);
    expect(nombreRequetes, 1);
  });

  test('Requetes pour deux lieux differents', () async {
    const Lieu paris = Lieu(
      nom: 'Paris',
      nomComplet: 'Paris, France',
      latitude: 48.8566,
      longitude: 2.3522,
    );

    int nombreRequetes = 0;

    final client = MockClient((request) async {
      nombreRequetes++;
      return http.Response(reponseJson, 200);
    });

    PowerService service = PowerService(client);

    await service.recupererTemperatures(orleans);
    await service.recupererTemperatures(paris);

    expect(nombreRequetes, 2);
    expect(service.cache.length, 2);

    await service.recupererTemperatures(orleans);

    expect(nombreRequetes, 2);
    expect(service.cacheUtilise, true);
  });
}
