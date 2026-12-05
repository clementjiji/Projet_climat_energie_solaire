import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:projet_climat_energie_solaire/models/lieu.dart';
import 'package:projet_climat_energie_solaire/models/detection_feu.dart';
import 'package:projet_climat_energie_solaire/services/firms_service.dart';

import 'package:projet_climat_energie_solaire/models/disponibilite_source.dart';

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

  test('Construction de lURL NASA FIRMS', () async {
    MockClient client = MockClient((requete) async {
      expect(requete.url.host, 'firms.modaps.eosdis.nasa.gov');

      expect(
        requete.url.path,
        startsWith('/api/area/csv/cle_test/VIIRS_SNPP_SP/'),
      );

      expect(requete.url.path, endsWith('/5/2022-08-05'));

      return http.Response(entete, 200);
    });

    FirmsService service = FirmsService(client, 'cle_test');

    await service.recupererDetections(
      lieu,
      50.0,
      DateTime(2022, 8, 5),
      5,
      'VIIRS_SNPP_SP',
    );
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

  test('Refus dune cle API manquante', () async {
    int nombreRequetes = 0;

    MockClient client = MockClient((requete) async {
      nombreRequetes = nombreRequetes + 1;

      return http.Response(entete, 200);
    });

    FirmsService service = FirmsService(client, '');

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

    expect(nombreRequetes, 0);
  });
  test('Refus dune duree superieure a cinq jours', () async {
    int nombreRequetes = 0;

    MockClient client = MockClient((requete) async {
      nombreRequetes = nombreRequetes + 1;

      return http.Response(entete, 200);
    });

    FirmsService service = FirmsService(client, 'cle_test');

    await expectLater(
      service.recupererDetections(
        lieu,
        50.0,
        DateTime(2022, 7, 15),
        6,
        'VIIRS_SNPP_SP',
      ),
      throwsException,
    );

    expect(nombreRequetes, 0);
  });
  test('Decoupage dune periode de 13 jours', () async {
    List<String> chemins = [];

    MockClient client = MockClient((requete) async {
      chemins.add(requete.url.path);

      return http.Response(entete, 200);
    });

    FirmsService service = FirmsService(client, 'cle_test');

    await service.recupererDetectionsPeriode(
      lieu,
      50.0,
      DateTime(2022, 7, 15),
      DateTime(2022, 7, 27),
      'VIIRS_SNPP_SP',
    );

    expect(chemins.length, 3);

    expect(chemins[0], endsWith('/5/2022-07-15'));
    expect(chemins[1], endsWith('/5/2022-07-20'));
    expect(chemins[2], endsWith('/3/2022-07-25'));
  });
  test('Regroupement des detections de plusieurs requetes', () async {
    MockClient client = MockClient((requete) async {
      return http.Response('$entete\n$ligne1\n$ligne2', 200);
    });

    FirmsService service = FirmsService(client, 'cle_test');

    List<DetectionFeu> detections = await service.recupererDetectionsPeriode(
      lieu,
      50.0,
      DateTime(2022, 7, 15),
      DateTime(2022, 7, 27),
      'VIIRS_SNPP_SP',
    );

    expect(detections.length, 6);
  });
  test('Recherche sur une seule journee', () async {
    List<String> chemins = [];

    MockClient client = MockClient((requete) async {
      chemins.add(requete.url.path);

      return http.Response(entete, 200);
    });

    FirmsService service = FirmsService(client, 'cle_test');

    await service.recupererDetectionsPeriode(
      lieu,
      50.0,
      DateTime(2022, 7, 15),
      DateTime(2022, 7, 15),
      'VIIRS_SNPP_SP',
    );

    expect(chemins.length, 1);
    expect(chemins[0], endsWith('/1/2022-07-15'));
  });
  test('Refus dune periode avec des dates inversees', () async {
    int nombreRequetes = 0;

    MockClient client = MockClient((requete) async {
      nombreRequetes = nombreRequetes + 1;

      return http.Response(entete, 200);
    });

    FirmsService service = FirmsService(client, 'cle_test');

    await expectLater(
      service.recupererDetectionsPeriode(
        lieu,
        50.0,
        DateTime(2022, 7, 27),
        DateTime(2022, 7, 15),
        'VIIRS_SNPP_SP',
      ),
      throwsException,
    );

    expect(nombreRequetes, 0);
  });

  test('Recuperation des disponibilites NOAA-20', () async {
    final client = MockClient((requete) async {
      return http.Response(
        'data_id,min_date,max_date\n'
        'MODIS_NRT,2026-09-01,2026-12-01\n'
        'VIIRS_NOAA20_NRT,2026-09-01,2026-12-01\n'
        'VIIRS_NOAA20_SP,2018-04-01,2026-08-31\n'
        'VIIRS_SNPP_SP,2012-01-20,2026-08-31',
        200,
      );
    });

    FirmsService service = FirmsService(client, 'cle_test');

    List<DisponibiliteSource> disponibilites = await service
        .recupererDisponibilites();

    expect(disponibilites.length, 2);

    expect(disponibilites[0].source, 'VIIRS_NOAA20_NRT');
    expect(disponibilites[0].dateDebut, DateTime.utc(2026, 9, 1));
    expect(disponibilites[0].dateFin, DateTime.utc(2026, 12, 1));

    expect(disponibilites[1].source, 'VIIRS_NOAA20_SP');
    expect(disponibilites[1].dateDebut, DateTime.utc(2018, 4, 1));
    expect(disponibilites[1].dateFin, DateTime.utc(2026, 8, 31));
  });

  test('Verification de l URL des disponibilites', () async {
    final client = MockClient((requete) async {
      expect(requete.url.host, 'firms.modaps.eosdis.nasa.gov');

      expect(requete.url.path, '/api/data_availability/csv/cle_test/ALL');

      return http.Response(
        'data_id,min_date,max_date\n'
        'VIIRS_NOAA20_SP,2018-04-01,2026-08-31',
        200,
      );
    });

    FirmsService service = FirmsService(client, 'cle_test');

    await service.recupererDisponibilites();
  });

  test('Erreur HTTP des disponibilites', () async {
    final client = MockClient((requete) async {
      return http.Response('Erreur serveur', 500);
    });

    FirmsService service = FirmsService(client, 'cle_test');

    await expectLater(service.recupererDisponibilites(), throwsException);
  });

  test('Reponse CSV de disponibilite invalide', () async {
    final client = MockClient((requete) async {
      return http.Response('Invalid MAP_KEY', 200);
    });

    FirmsService service = FirmsService(client, 'cle_test');

    await expectLater(service.recupererDisponibilites(), throwsException);
  });

  test('Ligne CSV de disponibilite incomplete', () async {
    final client = MockClient((requete) async {
      return http.Response(
        'data_id,min_date,max_date\n'
        'VIIRS_NOAA20_SP,2018-04-01',
        200,
      );
    });

    FirmsService service = FirmsService(client, 'cle_test');

    await expectLater(service.recupererDisponibilites(), throwsException);
  });

  test('Aucune source NOAA-20 disponible', () async {
    final client = MockClient((requete) async {
      return http.Response(
        'data_id,min_date,max_date\n'
        'MODIS_NRT,2026-09-01,2026-12-01\n'
        'VIIRS_SNPP_SP,2012-01-20,2026-08-31',
        200,
      );
    });

    FirmsService service = FirmsService(client, 'cle_test');

    await expectLater(service.recupererDisponibilites(), throwsException);
  });

  test('Selection automatique de la source SP', () async {
    List<String> chemins = [];

    final client = MockClient((requete) async {
      chemins.add(requete.url.path);

      if (requete.url.path.contains('data_availability')) {
        return http.Response(csvDisponibilites, 200);
      }

      return http.Response(entete, 200);
    });

    FirmsService service = FirmsService(client, 'cle_test');

    await service.recupererDetectionsAutomatiquement(
      lieu,
      50.0,
      DateTime(2022, 7, 15),
      DateTime(2022, 7, 19),
    );

    expect(chemins.length, 2);
    expect(chemins[0], contains('data_availability'));
    expect(chemins[1], contains('VIIRS_NOAA20_SP'));
    expect(chemins[1], endsWith('/5/2022-07-15'));
  });

  test('Selection automatique de la source NRT', () async {
    List<String> chemins = [];

    final client = MockClient((requete) async {
      chemins.add(requete.url.path);

      if (requete.url.path.contains('data_availability')) {
        return http.Response(csvDisponibilites, 200);
      }

      return http.Response(entete, 200);
    });

    FirmsService service = FirmsService(client, 'cle_test');

    await service.recupererDetectionsAutomatiquement(
      lieu,
      50.0,
      DateTime(2026, 11, 10),
      DateTime(2026, 11, 14),
    );

    expect(chemins.length, 2);
    expect(chemins[1], contains('VIIRS_NOAA20_NRT'));
    expect(chemins[1], endsWith('/5/2026-11-10'));
  });

  test('Selection automatique des deux sources', () async {
    List<String> chemins = [];

    final client = MockClient((requete) async {
      chemins.add(requete.url.path);

      if (requete.url.path.contains('data_availability')) {
        return http.Response(csvDisponibilites, 200);
      }

      return http.Response(entete, 200);
    });

    FirmsService service = FirmsService(client, 'cle_test');

    await service.recupererDetectionsAutomatiquement(
      lieu,
      50.0,
      DateTime(2026, 8, 25),
      DateTime(2026, 9, 8),
    );

    expect(chemins.length, 5);

    expect(chemins[1], contains('VIIRS_NOAA20_SP'));
    expect(chemins[1], endsWith('/5/2026-08-25'));

    expect(chemins[2], contains('VIIRS_NOAA20_SP'));
    expect(chemins[2], endsWith('/2/2026-08-30'));

    expect(chemins[3], contains('VIIRS_NOAA20_NRT'));
    expect(chemins[3], endsWith('/5/2026-09-01'));

    expect(chemins[4], contains('VIIRS_NOAA20_NRT'));
    expect(chemins[4], endsWith('/3/2026-09-06'));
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
