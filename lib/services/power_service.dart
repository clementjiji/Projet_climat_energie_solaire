//ce fichier permet de communiquer avec l'api nasa power pour récupérer les données climatiques et d'ensoleillement pour un lieu donné
//Il utilise la bibliothèque http pour effectuer les requêtes HTTP et jsonDecode pour convertir les réponses JSON en objets Dart
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/lieu.dart';
import '../models/temperature_annuelle.dart';

import '../models/ensoleillement_mensuel.dart';

class PowerService {
  final Map<String, List<EnsoleillementMensuel>> cacheEnsoleillement = {}; //cache pour stocker les données d'ensoleillement déjà récupérées pour éviter de refaire des requêtes inutiles
  final http.Client client; //client HTTP pour effectuer les requêtes à l'api nasa power
  final Map<String, List<TemperatureAnnuelle>> cache = {}; //cache pour stocker les données de température déjà récupérées 
  bool cacheUtilise = false; //Indiquer si les données proviennent du cache 
  PowerService(this.client); //constructeur pour initialiser le client HTTP utilisé pour effectuer les requêtes à l'api nasa power

  Future<List<TemperatureAnnuelle>> recupererTemperatures(Lieu lieu) async { //reçoit un objet Lieu et retourne une liste d'objets TemperatureAnnuelle représentant les températures annuelles pour ce lieu
    int anneeDebut = 1981;
    int anneeFin = DateTime.now().year - 1; //année actuelle non complète , donc annee-1

    cacheUtilise = false; //pour indiquer que les données ne proviennent pas du cache au départ

    String cleCache = '${lieu.latitude}_${lieu.longitude}_$anneeFin'; //clé unique pour identifier les données de température pour un lieu donné et une année donnée

    if (cache.containsKey(cleCache)) {//si les données de température pour ce lieu et cette année sont déjà dans le cache, on les retourne directement sans refaire une requête à l'api nasa power
      cacheUtilise = true;
      return cache[cleCache]!; //la valeur ne peut pas être nulle car on a vérifié qu'elle existe dans le cache
    }

    List<TemperatureAnnuelle> temperatures = [];

    final url = Uri.parse(
      'https://power.larc.nasa.gov/api/temporal/monthly/point'
      '?parameters=T2M' //température de l'air à deux mètres du sol
      '&community=RE' //RE pour Renewable Energy (énergie renouvelable)
      '&longitude=${lieu.longitude}'
      '&latitude=${lieu.latitude}'
      '&start=$anneeDebut'
      '&end=$anneeFin'
      '&format=JSON', //format souhaité
    );//construction de l'url pour la requête à l'api nasa power en utilisant les coordonnées du lieu et les années de début et de fin

    final response = await client.get(url);//envoi de la requête GET à l'api nasa power et attente de la réponse

    if (response.statusCode == 200) {
      Map<String, dynamic> data = jsonDecode(response.body);//conversion de la réponse JSON en objet Dart 

      Map<String, dynamic> donnees = data['properties']['parameter']['T2M'];

      for (int annee = anneeDebut; annee <= anneeFin; annee++) { 
        //la clé pour accéder aux données de température pour une année donnée est construite en ajoutant "13" à l'année (ex: 198113 pour l'année 1981)
        String cle = '${annee}13';

        if (donnees[cle] != null && donnees[cle] != -999.0) { //-999.0 = valeur absente
          double temperature = donnees[cle].toDouble(); //conversion de la valeur de température en double car elle peut être retournée sous forme de String par l'api nasa power

          TemperatureAnnuelle donnee = TemperatureAnnuelle(
            annee: annee,
            temperature: temperature,
          ); //création d'un objet TemperatureAnnuelle pour représenter la température annuelle pour cette année et ce lieu

          temperatures.add(donnee);
        }
      }

      if (temperatures.length != anneeFin - anneeDebut + 1) {
        throw Exception('Les données de température sont incomplètes');
      }

      cache[cleCache] = temperatures; //ajout des données de température pour ce lieu et cette année dans le cache pour éviter de refaire une requête à l'api nasa power la prochaine fois que ces données seront demandées

      return temperatures;
    } else {
      throw Exception('Erreur lors de la récupération des températures');
    }
  }

  Future<List<EnsoleillementMensuel>> recupererEnsoleillement(Lieu lieu) async {
    cacheUtilise = false;

    String cleCache = '${lieu.latitude}_${lieu.longitude}';

    if (cacheEnsoleillement.containsKey(cleCache)) { //containsKey pour vérifier si le cache contient déjà les données d'ensoleillement pour ce lieu
      cacheUtilise = true;
      return cacheEnsoleillement[cleCache]!; //la valeur ne peut pas être nulle car on a vérifié qu'elle existe dans le cache
    }

    final url = Uri.parse(
      'https://power.larc.nasa.gov/api/temporal/climatology/point'
      '?parameters=ALLSKY_SFC_SW_DWN'
      '&community=RE'
      '&longitude=${lieu.longitude}'
      '&latitude=${lieu.latitude}'
      '&format=JSON',
    );

    final response = await client.get(url);

    if (response.statusCode != 200) {
      throw Exception('Erreur lors de la récupération de l\'ensoleillement');
    }

    Map<String, dynamic> data = jsonDecode(response.body);
    Map<String, dynamic> donnees =
        data['properties']['parameter']['ALLSKY_SFC_SW_DWN'];

    const moisNasa = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ]; //pour accéder aux données d'ensoleillement pour chaque mois, on utilise les abréviations des mois utilisées par l'api nasa power

    List<EnsoleillementMensuel> ensoleillements = [];

    for (int i = 0; i < 12; i++) {
      var valeur = donnees[moisNasa[i]]; //récupération de la valeur d'ensoleillement pour le mois correspondant à l'itération en cours

      if (valeur == null || valeur == -999) {
        throw Exception('Les données d\'ensoleillement sont incomplètes');
      }

      ensoleillements.add(
        EnsoleillementMensuel(mois: i + 1, kwhParM2ParJour: valeur.toDouble()),
      ); //ajout d'un objet EnsoleillementMensuel à la liste des ensoleillements pour représenter l'ensoleillement moyen pour ce mois et ce lieu
    }

    cacheEnsoleillement[cleCache] = ensoleillements; //ajout des données d'ensoleillement pour ce lieu dans le cache pour éviter de refaire une requête à l'api nasa power la prochaine fois que ces données seront demandées

    return ensoleillements;
  }
}
