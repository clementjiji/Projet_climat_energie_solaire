//ce fichier représente l'interface graphique du module feux
import 'package:flutter/material.dart';

import '../models/lieu.dart';
import '../models/detection_feu.dart';
import '../services/firms_service.dart';

import '../utils/calcul_feux.dart';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class FeuxPage extends StatefulWidget {
  final Lieu? lieu;
  final FirmsService service;

  const FeuxPage({super.key, required this.lieu, required this.service});

  @override
  State<FeuxPage> createState() => _FeuxPageState();
}

class _FeuxPageState extends State<FeuxPage> {
  DateTime _dateDebut = DateTime.now().subtract(const Duration(days: 4));

  DateTime _dateFin = DateTime.now();

  double _distance = 50.0;

  List<DetectionFeu> _detections = [];

  bool _chargement = false;
  bool _rechercheEffectuee = false;

  String _messageErreur = '';

  String _formaterDate(DateTime date) {
    String jour = date.day.toString().padLeft(2, '0');
    String mois = date.month.toString().padLeft(2, '0');
    String annee = date.year.toString();

    return '$jour/$mois/$annee';
  }

  Future<void> _choisirDateDebut() async {
    DateTime? date = await showDatePicker(//ouvre un calendrier
      context: context,
      initialDate: _dateDebut,
      firstDate: DateTime(2018, 4, 1), //premiere date 1 avril 2018
      lastDate: DateTime.now(),
    );

    if (date != null && mounted) {
      setState(() {
        _dateDebut = date;

        if (_dateFin.isBefore(_dateDebut)) {
          _dateFin = _dateDebut; //si la date de fin est avant la date de début, on met la date de fin à la date de début
        }
        _effacerResultats(); //on efface les résultats de la recherche précédente
      });
    }
  }

  Future<void> _choisirDateFin() async {
    DateTime? date = await showDatePicker(
      context: context,
      initialDate: _dateFin,
      firstDate: _dateDebut,
      lastDate: DateTime.now(),
    );

    if (date != null && mounted) {
      setState(() {
        _dateFin = date;
        _effacerResultats();
      });
    }
  }

  Widget _afficherChoixDates() { //affiche les 2 boutons pour choisir les dates de début et de fin
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Date de début'),

        OutlinedButton.icon(
          onPressed: _chargement ? null : _choisirDateDebut,
          icon: const Icon(Icons.calendar_today),
          label: Text(_formaterDate(_dateDebut)),
        ),

        const SizedBox(height: 12),

        const Text('Date de fin'),

        OutlinedButton.icon(
          onPressed: _chargement ? null : _choisirDateFin,
          icon: const Icon(Icons.calendar_today),
          label: Text(_formaterDate(_dateFin)),
        ),
      ],
    );
  }

  Widget _afficherChoixDistance() { //affiche le slider pour choisir la distance de recherche
    return Column(
      children: [
        Text('Distance de recherche : ${_distance.toStringAsFixed(0)} km'),

        Slider(
          value: _distance,
          min: 10,
          max: 100,
          divisions: 9,
          label: '${_distance.toStringAsFixed(0)} km',
          onChanged: _chargement
              ? null
              : (valeur) {
                  setState(() {
                    _distance = valeur;
                    _effacerResultats();
                  });
                },
        ),
      ],
    );
  }

  Future<void> _rechercherDetections() async {
    Lieu? lieu = widget.lieu;
    //on vérifie qu'un lieu est sélectionné
    if (lieu == null) {
      return;
    }

    setState(() {
      _chargement = true;
      _messageErreur = '';
      _rechercheEffectuee = false;
      _detections = [];
    });

    try {
      List<DetectionFeu> resultats = await widget.service
          .recupererDetectionsAutomatiquement(
            lieu,
            _distance,
            _dateDebut,
            _dateFin,
          ); //on appelle le service pour récupérer les détections de feux sur la période choisie

      if (!mounted) {
        return;
      }

      setState(() {
        _detections = resultats;
        _chargement = false;
        _rechercheEffectuee = true;
      });//met à jour l'état de la page avec les résultats de la recherche
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _messageErreur = e.toString();
        _chargement = false;
      });
    }
  }

  Widget _afficherResultats() {
    if (_chargement) {
      return const Column(
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 12),
          Text('Recherche des détections en cours...'),
        ],
      );
    }

    if (_messageErreur.isNotEmpty) {
      return Column(
        children: [
          Text(
            _messageErreur,
            style: const TextStyle(color: Colors.red),
            textAlign: TextAlign.center,
          ),
          ElevatedButton(
            onPressed: _rechercherDetections,
            child: const Text('Réessayer'),
          ),
        ],
      );
    }

    if (!_rechercheEffectuee) {
      return const Text(
        'Choisissez une période et lancez la recherche.',
        textAlign: TextAlign.center,
      );
    }

    if (_detections.isEmpty) {
      return const Text(
        'Aucune détection trouvée sur cette période.',
        textAlign: TextAlign.center,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _afficherStatistiques(),

        const SizedBox(height: 20),

        const Text(
          'Carte des détections',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 12),

        _afficherCarte(),

        const SizedBox(height: 8),

        const Text(
          'Vert : lieu sélectionné\n'
          'Orange : détections thermiques\n'
          'Rectangle orange : zone de recherche',
          style: TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  Widget _afficherBoutonRecherche() {
    return ElevatedButton.icon(
      onPressed: _chargement ? null : _rechercherDetections,
      icon: const Icon(Icons.search),
      label: const Text('Rechercher les détections'),
    );
  }

  Widget _afficherCarteStatistique( //affiche une carte avec un titre, une valeur et une icône
    String titre,
    String valeur,
    IconData icone,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icone, color: Colors.deepOrange, size: 30),

            const SizedBox(height: 8),

            Text(titre, textAlign: TextAlign.center),

            const SizedBox(height: 8),

            Text(
              valeur,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _afficherStatistiques() { //affiche les statistiques sur les détections trouvées
    DateTime? jourPlusActif = trouverJourPlusActif(_detections);

    double intensiteMaximale = calculerIntensiteMaximale(_detections);

    String jour = 'Indisponible';

    if (jourPlusActif != null) {
      jour = _formaterDate(jourPlusActif);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _afficherCarteStatistique(
          'Détections sur la période',
          _detections.length.toString(),
          Icons.local_fire_department,
        ),

        const SizedBox(height: 8),

        Row(
          children: [
            Expanded(
              child: _afficherCarteStatistique(
                'Jour le plus actif',
                jour,
                Icons.calendar_today,
              ),
            ),

            Expanded(
              child: _afficherCarteStatistique(
                'Intensité maximale',
                '${intensiteMaximale.toStringAsFixed(2)} MW',
                Icons.local_fire_department,
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.lieu == null) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Text('Veuillez sélectionner un lieu pour rechercher les feux.'),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Recherche de détections',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 16),

          _afficherChoixDates(),

          const SizedBox(height: 16),

          _afficherChoixDistance(),
          const SizedBox(height: 16),
          _afficherAvertissement(),
          _afficherBoutonRecherche(),

          const SizedBox(height: 20),

          _afficherResultats(),
          const SizedBox(height: 16),

          const Text(
            'Une détection correspond à un pixel chaud détecté '
            'par satellite, pas nécessairement à un incendie distinct.',
            style: TextStyle(fontSize: 12),
          ),

          const SizedBox(height: 8),

          const Text(
            'Source : NASA FIRMS - VIIRS NOAA-20',
            style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }

  List<Marker> _creerMarqueurs() { //crée les marqueurs pour le lieu sélectionné et les détections trouvées
    List<Marker> marqueurs = [];

    Lieu? lieu = widget.lieu;

    if (lieu != null) {
      marqueurs.add(
        Marker(
          point: LatLng(lieu.latitude, lieu.longitude),
          width: 40,
          height: 40,
          child: const Icon(Icons.location_on, color: Colors.green, size: 40),
        ),
      );
    }

    for (DetectionFeu detection in _detections) {
      marqueurs.add(
        Marker(
          point: LatLng(detection.latitude, detection.longitude),
          width: 10,
          height: 10,
          child: const Icon(Icons.circle, color: Colors.deepOrange, size: 10),
        ),
      );
    }

    return marqueurs;
  }

  Widget _afficherCarte() {
    Lieu lieu = widget.lieu!;

    return SizedBox(
      height: 350,
      child: FlutterMap(
        options: MapOptions(
          initialCenter: LatLng(lieu.latitude, lieu.longitude),
          initialZoom: 8,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.projet_climat_energie_solaire',
          ),

          PolygonLayer(
            polygons: [
              Polygon(
                points: _creerRectangle(),
                color: Colors.orange.withValues(alpha: 0.1),
                borderColor: Colors.deepOrange,
                borderStrokeWidth: 2,
              ),
            ],
          ),
          MarkerLayer(markers: _creerMarqueurs()),

          const RichAttributionWidget(
            attributions: [TextSourceAttribution('OpenStreetMap contributors')],
          ),
        ],
      ),
    );
  }

  void _effacerResultats() {
    _detections = [];
    _rechercheEffectuee = false;
    _messageErreur = '';
  }

  List<LatLng> _creerRectangle() {
    Lieu lieu = widget.lieu!;

    String rectangle = calculerRectangle(lieu, _distance);

    List<String> coordonnees = rectangle.split(','); //sépare la chaîne en 4 parties : ouest, sud, est, nord

    double ouest = double.parse(coordonnees[0]);
    double sud = double.parse(coordonnees[1]);
    double est = double.parse(coordonnees[2]);
    double nord = double.parse(coordonnees[3]);

    List<LatLng> points = [
      LatLng(sud, ouest),
      LatLng(nord, ouest),
      LatLng(nord, est),
      LatLng(sud, est),
    ];

    return points;
  }

  Widget _afficherAvertissement() {
    int nombreJours = _dateFin.difference(_dateDebut).inDays + 1;

    if (nombreJours > 90) {
      return const Text(
        'Attention : une longue période peut nécessiter '
        'plusieurs minutes de recherche.',
        style: TextStyle(color: Colors.orange),
        textAlign: TextAlign.center,
      );
    }

    return const SizedBox.shrink();
  }
}
