import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/lieu.dart';

class NominatimService {
  final http.Client client;
  DateTime? derniereRequete;

  NominatimService(this.client);

  void verifierDelai() {
    DateTime maintenant = DateTime.now();

    if (derniereRequete != null) {
      Duration difference = maintenant.difference(derniereRequete!);

      if (difference.inMilliseconds < 1000) {
        throw Exception(
          'Veuillez attendre une seconde avant une nouvelle recherche',
        );
      }
    }

    derniereRequete = maintenant;
  }

  Future<List<Lieu>> rechercherLieu(String recherche) async {
    List<Lieu> lieux = [];

    if (recherche.trim().isEmpty) {
      return lieux;
    }
    verifierDelai();

    String texte = Uri.encodeQueryComponent(recherche);

    final url = Uri.parse(
      'https://nominatim.openstreetmap.org/search?q=$texte&format=json&limit=5',
    );

    final response = await client
        .get(
          url,
          headers: {'User-Agent': 'ProjetClimatEnergieSolaire-M1-Orleans'},
        )
        .timeout(Duration(seconds: 10));

    if (response.statusCode == 200) {
      String contenu = utf8.decode(response.bodyBytes);
      dynamic data = jsonDecode(contenu);

      if (data is! List) {
        throw Exception('Reponse Nominatim invalide');
      }

      for (var element in data) {
        Lieu lieu = Lieu.fromNominatim(element);
        lieux.add(lieu);
      }

      return lieux;
    } else {
      throw Exception('Erreur lors de la recherche du lieu');
    }
  }

  Future<Lieu> rechercherParCoordonnees(
    double latitude,
    double longitude,
  ) async {
    verifierDelai();
    final url = Uri.parse(
      'https://nominatim.openstreetmap.org/reverse?lat=$latitude&lon=$longitude&format=json',
    );

    final response = await client
        .get(
          url,
          headers: {'User-Agent': 'ProjetClimatEnergieSolaire-M1-Orleans'},
        )
        .timeout(Duration(seconds: 10));

    if (response.statusCode == 200) {
      String contenu = utf8.decode(response.bodyBytes);
      dynamic data = jsonDecode(contenu);

      if (data is! Map<String, dynamic>) {
        throw Exception('Reponse Nominatim invalide');
      }

      if (data['display_name'] is! String) {
        throw Exception('Adresse introuvable');
      }

      String nomComplet = data['display_name'];
      String nom = nomComplet;

      if (data['address'] != null) {
        Map<String, dynamic> adresse = data['address'];

        if (adresse['city'] != null) {
          nom = adresse['city'];
        } else if (adresse['town'] != null) {
          nom = adresse['town'];
        } else if (adresse['village'] != null) {
          nom = adresse['village'];
        }
      }

      Lieu lieu = Lieu(
        nom: nom,
        nomComplet: nomComplet,
        latitude: latitude,
        longitude: longitude,
      );

      return lieu;
    } else {
      throw Exception('Erreur lors de la recherche par coordonnees');
    }
  }
}
