//Ce fichier représente l'interface qui permet à l'utilisateur de choisir un lieu soit en:
// En saisissant une ville ou une adresse dans un champ de recherche.
//En effectuant un appui long sur la carte OpenStreetMap.
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../models/lieu.dart';
import '../services/nominatim_service.dart';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class LieuPage extends StatefulWidget {
  const LieuPage({super.key});

  @override
  State<LieuPage> createState() {
    return _LieuPageState();
  }
}

class _LieuPageState extends State<LieuPage> {
  final TextEditingController _controleur = TextEditingController(); //contrôleur pour gérer le champ de saisie de la recherche
  final http.Client _client = http.Client(); //client HTTP pour effectuer les requêtes vers l'API Nominatim
  late NominatimService _service; //service pour interagir avec l'API Nominatim (ses méthodes)
//Nous avons déclaré _service avec late parce que nous l'initialisons dans initState() et non lors de sa déclaration

  List<Lieu> _resultats = []; //liste des lieux trouvés par la recherche

  bool _chargement = false; //indique si une recherche est en cours

  String _messageErreur = ''; //message d'erreur à afficher à l'utilisateur

  bool _rechercheEffectuee = false; //indique si une recherche a été effectuée pour afficher un message approprié à l'utilisateur

  final LatLng _centreCarte = const LatLng(47.9030936, 1.9085115); //coordonnées d'Orléans pour centrer la carte au démarrage

  final MapController _controleurCarte = MapController(); //contrôleur pour manipuler la carte (zoom, déplacement, etc.)
  Lieu? _lieuSelectionne; //conserve le lieu sélectionné par l'utilisateur
  @override
  void initState() { //initialisation de l'état du widget
  //pour créer notre service Nominatim en lui transmettant le client HTTP
    super.initState();

    _service = NominatimService(_client);
  }

  Future<void> _rechercher() async { //recherche textuelle
    if (_chargement) {
      return;
    }

    String saisie = _controleur.text.trim();

    if (saisie.isEmpty) {
      setState(() {
        _messageErreur = 'Veuillez saisir une ville ou une adresse.';
        _resultats = [];
        _rechercheEffectuee = false;
      });

      return;
    }

    FocusScope.of(context).unfocus(); //pour fermer le clavier virtuel après la saisie de l'utilisateur

    setState(() { //mise à jour de l'état du widget pour indiquer qu'une recherche est en cours
      _chargement = true;
      _messageErreur = '';
      _resultats = [];
      _rechercheEffectuee = true;
    });

    try {//appel de la méthode rechercherLieu du service Nominatim pour obtenir les résultats de la recherche
      List<Lieu> lieux = await _service.rechercherLieu(saisie);

      if (!mounted) { //vérification que le widget est toujours monté avant de mettre à jour l'état
        return;
      }

      setState(() { //mise à jour de l'état du widget avec les résultats de la recherche
        _resultats = lieux;
        _chargement = false;
      });
    } catch (erreur) { //si l'api ne répond pas
      if (!mounted) { //car, Pendant que nous attendons la réponse de l'api, l'utilisateur peut quitter la page
        return;
      }

      setState(() {
        _messageErreur = 'Impossible de récupérer les lieux. Réessayez.';
        _chargement = false;
      });
    }
  }

  void _selectionnerLieu(Lieu lieu) { //sélectionner un résultat
    setState(() {
      _lieuSelectionne = lieu;
    });

    LatLng position = LatLng(lieu.latitude, lieu.longitude); 
    //création d'un objet LatLng à partir des coordonnées du lieu sélectionné

    _controleurCarte.move(position, 13.0);
    //déplacement de la carte vers le lieu sélectionné avec un niveau de zoom de 13
  }

  Future<void> _selectionnerParCarte(LatLng position) async { //sélectionner un lieu en effectuant un appui long sur la carte
    if (_chargement) {
      return;
    }

    setState(() {
      _chargement = true;
      _messageErreur = '';
    });

    try {
      Lieu lieu = await _service.rechercherParCoordonnees(
        position.latitude,
        position.longitude,
      ); //appel de la méthode rechercherParCoordonnees du service Nominatim pour obtenir le lieu correspondant aux coordonnées de l'appui long

      if (!mounted) {
        return;
      }

      _selectionnerLieu(lieu);

      setState(() {
        _chargement = false;
      });
    } catch (erreur) {
      if (!mounted) {
        return;
      }

      setState(() {
        _messageErreur = 'Impossible de récupérer cette adresse. Réessayez.';
        _chargement = false;
      });
    }
  }

  Widget _afficherResultats() {
    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
      //affichage d'un indicateur de chargement pendant la recherche
    }

    if (_messageErreur.isNotEmpty) { //affichage d'un message d'erreur si la recherche a échoué
      return Center(
        child: Text(
          _messageErreur,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.red),
        ),
      );
    }

    if (!_rechercheEffectuee) {//si aucune recherche effectuée
      return const Center(child: Text('Saisissez une ville ou une adresse.'));
    }

    if (_resultats.isEmpty) {
      return const Center(child: Text('Aucun lieu trouvé.'));
    }

    return ListView.builder( //affichage des résultats de la recherche sous forme de liste
      itemCount: _resultats.length,
      itemBuilder: (context, index) {//pour chaque résultat, on crée un ListTile avec le nom et le nom complet du lieu
        Lieu lieu = _resultats[index];

        return ListTile(
          leading: const Icon(Icons.location_on),
          title: Text(lieu.nom),
          subtitle: Text(lieu.nomComplet),
          onTap: () {
            _selectionnerLieu(lieu);
          },
        );
      },
    );
  }

  Widget _afficherCarte() { //affichage de la carte OpenStreetMap avec la possibilité de sélectionner un lieu par appui long
    return FlutterMap( //widget pour afficher la carte OpenStreetMap
      mapController: _controleurCarte,
      options: MapOptions(
        initialCenter: _centreCarte,
        initialZoom: 12.0,
        onLongPress: (positionEcran, positionCarte) {
          _selectionnerParCarte(positionCarte);//appel de la méthode pour sélectionner un lieu par appui long sur la carte
        },
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', //URL du serveur de tuiles OpenStreetMap
          userAgentPackageName: 'com.example.projet_climat_energie_solaire', //nom du package de l'application pour l'API Nominatim
        ),
        if (_lieuSelectionne != null) //si un lieu est sélectionné, on affiche un marqueur sur la carte à l'emplacement du lieu
          MarkerLayer(
            markers: [
              Marker(
                point: LatLng(
                  _lieuSelectionne!.latitude,
                  _lieuSelectionne!.longitude,
                ),
                width: 40,
                height: 40,
                child: const Icon(
                  Icons.location_on,
                  color: Colors.red,
                  size: 40,
                ),
              ),
            ],
          ),
        RichAttributionWidget( //affichage de l'attribution OpenStreetMap en bas à droite de la carte
          attributions: [TextSourceAttribution('OpenStreetMap contributors')],
        ),
      ],
    );
  }

  Widget _afficherLieuSelectionne() {
    if (_lieuSelectionne == null) {
      return const Text('Aucun lieu sélectionné', textAlign: TextAlign.center);
    }

    Lieu lieu = _lieuSelectionne!; //! pour indiquer que _lieuSelectionne n'est pas null à ce stade

    return Card( //affichage des informations du lieu sélectionné dans une carte
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Lieu sélectionné',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(lieu.nom),
            Text(lieu.nomComplet, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            Text('Latitude : ${lieu.latitude.toStringAsFixed(4)}'),
            Text('Longitude : ${lieu.longitude.toStringAsFixed(4)}'),
          ],
        ),
      ),
    );
  }

  void _confirmerLieu() { //retourne le lieu sélectionné à la page d'accueil
    if (_lieuSelectionne != null && !_chargement) {
      Navigator.pop(context, _lieuSelectionne); //permet de fermer la page actuelle et de revenir à la page précédente
    }
  }

  @override
  void dispose() { //libération des ressources utilisées par le widget
    _controleur.dispose();
    _controleurCarte.dispose();
    _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) { //construction de l'interface utilisateur de la page
    return Scaffold(
      appBar: AppBar(title: const Text('Choisir un lieu')),
      body: Padding(
        padding: const EdgeInsets.all(16), 
        child: Column(
          children: [
            TextField(
              controller: _controleur,
              decoration: const InputDecoration(
                labelText: 'Ville ou adresse',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _chargement ? null : _rechercher,
              child: const Text('Rechercher'),
            ),
            const SizedBox(height: 16),
            Expanded(child: _afficherResultats()),
            const Text(
              'Maintenez un appui sur la carte pour choisir un lieu.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 8),
            const SizedBox(height: 16),
            Expanded(child: _afficherCarte()),
            const Text(
              '© OpenStreetMap contributors',
              style: TextStyle(fontSize: 10),
            ),
            const SizedBox(height: 8),

            _afficherLieuSelectionne(),

            const SizedBox(height: 8),

            ElevatedButton( //bouton pour confirmer le lieu sélectionné et revenir à la page d'accueil
              onPressed: _lieuSelectionne == null || _chargement
                  ? null
                  : _confirmerLieu,
              child: const Text('Confirmer le lieu'),
            ),
          ],
        ),
      ),
    );
  }
}
