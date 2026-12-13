//Ce fichier permet à notre application de communiquer avec l'API Nominatim pour rechercher des lieux géographiques.

import 'dart:convert'; //pour utiliser jsonDecode et utf8.decode

import 'package:http/http.dart' as http;

import '../models/lieu.dart';

class NominatimService {
  final http.Client client; //client HTTP pour effectuer les requetes
  DateTime? derniereRequete; //date et heure de la derniere requete pour respecter la limite d'une requete par seconde

  NominatimService(this.client); //constructeur ici au lieu de le créer dans le service pour pouvoir le mocker dans les tests unitaires

  void verifierDelai() { //pour vérifier la limite d'utilisation de l'API Nominatim (1 requete par seconde)
    DateTime maintenant = DateTime.now();

    if (derniereRequete != null) {
      Duration difference = maintenant.difference(derniereRequete!);

      if (difference.inMilliseconds < 1000) {
        throw Exception('Veuillez attendre une seconde avant une nouvelle recherche',);
      }}

    derniereRequete = maintenant;
  }

  Future<List<Lieu>> rechercherLieu(String recherche) async {
    //une liste retournée , car Nominatim peut retourner plusieurs résultats pour une recherche
    List<Lieu> lieux = [];
    if (recherche.trim().isEmpty) {
      return lieux;
    }
    verifierDelai();

    //pour encoder les caractères spéciaux dans la recherche
    String texte = Uri.encodeQueryComponent(recherche);

    //5 résultats maximum par recherche pour ne pas surcharger l'API Nominatim
    final url = Uri.parse('https://nominatim.openstreetmap.org/search?q=$texte&format=json&limit=5',);

    final response = await client //await pour attendre la réponse de l'API Nominatim sans bloquer l'app
        .get(url, headers: {'User-Agent': 'ProjetClimatEnergieSolaire'},) //envoi d'une requete GET pour récupérer les données de l'API  et User-Agent pour identifier l'app
        .timeout(Duration(seconds: 10)); //timeout pour éviter que l'app ne reste bloquée si l'API Nominatim ne répond pas
    if (response.statusCode == 200) { //succès
      String contenu = utf8.decode(response.bodyBytes); //les caractères spéciaux 
      dynamic data = jsonDecode(contenu); //json en données Dart

      if (data is! List) {
        throw Exception('Reponse Nominatim invalide'); }

      for (var element in data) {
        Lieu lieu = Lieu.fromNominatim(element); //création d'un objet Lieu à partir des données de Nominatim
        lieux.add(lieu);}

      return lieux;
    } else {
      throw Exception('Erreur lors de la recherche du lieu');
    }
  }

  Future<Lieu> rechercherParCoordonnees(double latitude, double longitude,) async { //lors  d'un appui long
    verifierDelai();
    final url = Uri.parse('https://nominatim.openstreetmap.org/reverse?lat=$latitude&lon=$longitude&format=json',);

    final response = await client
        .get(url, headers: {'User-Agent': 'ProjetClimatEnergieSolaire'},)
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

      //Nominatim ne fournit pas toujours le nom de la ville, du village ou de la commune, donc on essaie de le récupérer dans l'adresse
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
