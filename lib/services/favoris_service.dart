//Ce fichier permet de gérer les favoris de l'application en utilisant la bibliothèque SharedPreferences pour stocker les données localement sur l'appareil.

import 'dart:convert'; //pour utiliser jsonEncode et jsonDecode

import 'package:shared_preferences/shared_preferences.dart';

import '../models/lieu.dart';

class FavorisService {
  static const String cleFavoris = 'favoris'; //clé utilisée pour stocker la liste des favoris dans SharedPreferences
  Future<void> sauvegarderFavoris(List<Lieu> favoris) async {
    final prefs = await SharedPreferences.getInstance(); //récupération de l'instance de SharedPreferences pour accéder aux données stockées localement

    List<String> favorisJson = [];
    //conversion de la liste des favoris en une liste de chaînes JSON pour pouvoir les stocker dans SharedPreferences

    for (Lieu lieu in favoris) {
      Map<String, dynamic> json = lieu.toJson();

      String texteJson = jsonEncode(json);

      favorisJson.add(texteJson);
    }

    bool succes = await prefs.setStringList(cleFavoris, favorisJson); //sauvegarde de la liste des favoris dans SharedPreferences en utilisant la clé définie précédemment

    if (succes == false) {
      throw Exception('Erreur lors de la sauvegarde des favoris');
    }
  }

  Future<List<Lieu>> chargerFavoris() async {
    //chargement de la liste des favoris depuis SharedPreferences
    final prefs = await SharedPreferences.getInstance();

    List<Lieu> favoris = [];

    List<String>? favorisJson = prefs.getStringList(cleFavoris);
    //récupération de la liste des favoris stockée dans SharedPreferences en utilisant la clé définie précédemment
    if (favorisJson == null) {
      return favoris;
    }

    for (String texteJson in favorisJson) { //conversion de chaque chaîne JSON en un objet Lieu pour pouvoir les utiliser dans l'application
      Map<String, dynamic> json = jsonDecode(texteJson);

      Lieu lieu = Lieu.fromJson(json);

      favoris.add(lieu);
    }

    return favoris;
  }

  bool estFavori(Lieu lieu, List<Lieu> favoris) {
    for (Lieu favori in favoris) {
      if (favori.latitude == lieu.latitude &&
          favori.longitude == lieu.longitude) {
        return true;
      }
    }

    return false;
  }

  Future<void> ajouterFavori(Lieu lieu) async {
    List<Lieu> favoris = await chargerFavoris();

    if (estFavori(lieu, favoris) == false) {
      favoris.add(lieu);

      await sauvegarderFavoris(favoris); //sauvegarde de la liste des favoris mise à jour dans SharedPreferences
      //await est utilisé pour attendre la fin de l'opération de sauvegarde avant de continuer l'exécution du code
    }
  }

  Future<void> supprimerFavori(Lieu lieu) async {
    List<Lieu> favoris = await chargerFavoris();

    List<Lieu> nouveauxFavoris = [];

    for (Lieu favori in favoris) {
      if (favori.latitude == lieu.latitude &&
          favori.longitude == lieu.longitude) {
        // On ne conserve pas le lieu à supprimer.
      } else {
        nouveauxFavoris.add(favori);
      }
    }

    await sauvegarderFavoris(nouveauxFavoris);
  }
}
