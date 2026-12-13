import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:projet_climat_energie_solaire/models/lieu.dart';
import 'package:projet_climat_energie_solaire/models/detection_feu.dart';
import 'package:projet_climat_energie_solaire/services/firms_service.dart';

void main() {
  const Lieu lieu = Lieu(
    nom: 'Bordeaux',
    nomComplet: 'Bordeaux, France',
    latitude: 44.84,
    longitude: -0.58,
  );

  const String entete =
      'latitude,longitude,bright_ti4,scan,track,acq_date,acq_time,'
      'satellite,instrument,confidence,version,bright_ti5,frp,daynight,type';

  const String ligne1 =
      '44.49651,-0.4897,338.52,0.56,0.51,2022-07-15,120,N,VIIRS,n,2,298.28,30.9,N,0';

  const String ligne2 =
      '44.49699,-0.49685,345.65,0.56,0.51,2022-07-15,120,N,VIIRS,n,2,297.13,30.85,N,0';

  const String csvDisponibilites =
      'data_id,min_date,max_date\n'
      'VIIRS_NOAA20_SP,2018-04-01,2026-08-31\n'
      'VIIRS_NOAA20_NRT,2026-09-01,2026-12-01';

  test('Recuperation des detections NASA FIRMS', () async {
    MockClient client = MockClient((requete) async {
      return http.Response('$entete\n$ligne1\n$ligne2', 200);
    });

    FirmsService service = FirmsService(client, 'cle_test');

    List<DetectionFeu> detections = await service.recupererDetections(
      lieu,
      50.0,
      DateTime(2022, 7, 15),
      5,
      'VIIRS_SNPP_SP',
    );

    expect(detections.length, 2);
    expect(detections[0].latitude, 44.49651);
    expect(detections[0].frp, 30.9);
    expect(detections[1].frp, 30.85);
  });

  test('Aucune detection sur la periode', () async {
    MockClient client = MockClient((requete) async {
      return http.Response(entete, 200);
    });

    FirmsService service = FirmsService(client, 'cle_test');

    List<DetectionFeu> detections = await service.recupererDetections(
      lieu,
      50.0,
      DateTime(2022, 7, 15),
      5,
      'VIIRS_SNPP_SP',
    );

    expect(detections.isEmpty, true);
  });

  test('Gestion dune erreur HTTP', () async {
    MockClient client = MockClient((requete) async {
      return http.Response('Erreur serveur', 500);
    });

    FirmsService service = FirmsService(client, 'cle_test');

    await expectLater(
      service.recupererDetections(
        lieu,
        50.0,
        DateTime(2022, 7, 15),
        5,
        'VIIRS_SNPP_SP',
      ),
      throwsException,
    );
  });

  test('Refus dune reponse CSV invalide', () async {
    MockClient client = MockClient((requete) async {
      return http.Response('Invalid MAP_KEY', 200);
    });

    FirmsService service = FirmsService(client, 'cle_test');

    await expectLater(
      service.recupererDetections(
        lieu,
        50.0,
        DateTime(2022, 7, 15),
        5,
        'VIIRS_SNPP_SP',
      ),
      throwsException,
    );
  });

  test('Refus dune periode indisponible', () async {
    int nombreRequetes = 0;

    final client = MockClient((requete) async {
      nombreRequetes++;

      return http.Response(csvDisponibilites, 200);
    });

    FirmsService service = FirmsService(client, 'cle_test');

    await expectLater(
      service.recupererDetectionsAutomatiquement(
        lieu,
        50.0,
        DateTime(2015, 7, 10),
        DateTime(2015, 7, 15),
      ),
      throwsException,
    );

    expect(nombreRequetes, 1);
  });
}