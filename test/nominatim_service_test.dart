import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:projet_climat_energie_solaire/models/lieu.dart';
import 'package:projet_climat_energie_solaire/services/nominatim_service.dart';

void main() {
  test('Recherche de la ville Orleans', () async {
    // Simulation de la réponse de Nominatim
    String reponse = '''
    [
      {
        "name": "Orléans",
        "display_name": "Orléans, Loiret, France",
        "lat": "47.9030936",
        "lon": "1.9085115"
      }
    ]
    ''';

    // Création du faux client HTTP
    MockClient client = MockClient((request) async {
      return http.Response(
        reponse,
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    // Création du service
    NominatimService service = NominatimService(client);

    // Recherche de la ville
    List<Lieu> lieux = await service.rechercherLieu('Orléans');

    // Vérification des résultats
    expect(lieux.length, 1);
    expect(lieux[0].nom, 'Orléans');
    expect(lieux[0].nomComplet, 'Orléans, Loiret, France');
    expect(lieux[0].latitude, 47.9030936);
    expect(lieux[0].longitude, 1.9085115);

    client.close();
  });

  test('Recherche sans resultat', () async {
    MockClient client = MockClient((request) async {
      return http.Response('[]', 200);
    });

    NominatimService service = NominatimService(client);

    List<Lieu> lieux = await service.rechercherLieu('VilleInconnue');

    expect(lieux.isEmpty, true);

    client.close();
  });

  test('Recherche avec une saisie vide', () async {
    int nombreRequetes = 0;

    MockClient client = MockClient((request) async {
      nombreRequetes = nombreRequetes + 1;

      return http.Response('[]', 200);
    });

    NominatimService service = NominatimService(client);

    List<Lieu> lieux = await service.rechercherLieu('');

    expect(lieux.isEmpty, true);
    expect(nombreRequetes, 0);

    client.close();
  });

  test('Erreur du serveur Nominatim', () async {
    MockClient client = MockClient((request) async {
      return http.Response('Erreur serveur', 500);
    });

    NominatimService service = NominatimService(client);

    await expectLater(service.rechercherLieu('Orléans'), throwsException);

    client.close();
  });

  test('Recherche par coordonnees', () async {
    String reponse = '''
  {
    "name": "",
    "display_name": "Rue d'Escures, Orléans, France",
    "lat": "47.9030268",
    "lon": "1.9083884",
    "address": {
      "city": "Orléans",
      "country": "France"
    }
  }
  ''';

    MockClient client = MockClient((request) async {
      return http.Response(
        reponse,
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    NominatimService service = NominatimService(client);

    Lieu lieu = await service.rechercherParCoordonnees(47.9030936, 1.9085115);

    expect(lieu.nom, 'Orléans');
    expect(lieu.nomComplet, "Rue d'Escures, Orléans, France");
    expect(lieu.latitude, 47.9030936);
    expect(lieu.longitude, 1.9085115);

    client.close();
  });

  test('Recherche sans nom de ville', () async {
    String reponse = '''
  {
    "display_name": "Route forestiere, Loiret, France",
    "address": {
      "country": "France"
    }
  }
  ''';

    MockClient client = MockClient((request) async {
      return http.Response(reponse, 200);
    });

    NominatimService service = NominatimService(client);

    Lieu lieu = await service.rechercherParCoordonnees(47.85, 2.10);

    expect(lieu.nom, 'Route forestiere, Loiret, France');

    client.close();
  });

  test('Erreur de recherche par coordonnees', () async {
    MockClient client = MockClient((request) async {
      return http.Response('Erreur serveur', 500);
    });

    NominatimService service = NominatimService(client);

    await expectLater(
      service.rechercherParCoordonnees(47.90, 1.90),
      throwsException,
    );

    client.close();
  });

  test('Limitation des requetes Nominatim', () async {
    int nombreRequetes = 0;

    MockClient client = MockClient((request) async {
      nombreRequetes = nombreRequetes + 1;

      return http.Response('[]', 200);
    });

    NominatimService service = NominatimService(client);

    // Premiere recherche autorisee
    await service.rechercherLieu('Orleans');

    // Deuxieme recherche trop rapprochee
    await expectLater(
      service.rechercherParCoordonnees(47.90, 1.90),
      throwsException,
    );

    expect(nombreRequetes, 1);

    client.close();
  });
  test('Recherche autorisee apres une seconde', () async {
    int nombreRequetes = 0;

    MockClient client = MockClient((request) async {
      nombreRequetes = nombreRequetes + 1;

      return http.Response('[]', 200);
    });

    NominatimService service = NominatimService(client);

    await service.rechercherLieu('Orleans');

    await Future.delayed(Duration(seconds: 1));

    await service.rechercherLieu('Paris');

    expect(nombreRequetes, 2);

    client.close();
  });

test('Format de recherche invalide', () async {
  MockClient client = MockClient((request) async {
    return http.Response('{}', 200);
  });

  NominatimService service = NominatimService(client);

  await expectLater(
    service.rechercherLieu('Orleans'),
    throwsException,
  );

  client.close();
});

test('Adresse introuvable', () async {
  String reponse = '''
  {
    "error": "Unable to geocode"
  }
  ''';

  MockClient client = MockClient((request) async {
    return http.Response(reponse, 200);
  });

  NominatimService service = NominatimService(client);

  await expectLater(
    service.rechercherParCoordonnees(47.90, 1.90),
    throwsException,
  );

  client.close();
});
}
