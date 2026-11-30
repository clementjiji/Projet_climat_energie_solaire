import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/lieu.dart';

class FavorisService {
  static const String cleFavoris = 'favoris';
  Future<void> sauvegarderFavoris(List<Lieu> favoris) async {
    final prefs = await SharedPreferences.getInstance();

    List<String> favorisJson = [];

    for (Lieu lieu in favoris) {
      Map<String, dynamic> json = lieu.toJson();

      String texteJson = jsonEncode(json);

      favorisJson.add(texteJson);
    }

    bool succes = await prefs.setStringList(cleFavoris, favorisJson);

    if (succes == false) {
      throw Exception('Erreur lors de la sauvegarde des favoris');
    }
  }

  Future<List<Lieu>> chargerFavoris() async {
    final prefs = await SharedPreferences.getInstance();

    List<Lieu> favoris = [];

    List<String>? favorisJson = prefs.getStringList(cleFavoris);

    if (favorisJson == null) {
      return favoris;
    }

    for (String texteJson in favorisJson) {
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

      await sauvegarderFavoris(favoris);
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
