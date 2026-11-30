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
  final TextEditingController _controleur = TextEditingController();
  final http.Client _client = http.Client();
  late NominatimService _service;

  List<Lieu> _resultats = [];

  bool _chargement = false;

  String _messageErreur = '';

  bool _rechercheEffectuee = false;

  final LatLng _centreCarte = const LatLng(47.9030936, 1.9085115);

  final MapController _controleurCarte = MapController();
  Lieu? _lieuSelectionne;
  @override
  void initState() {
    super.initState();

    _service = NominatimService(_client);
  }

  Future<void> _rechercher() async {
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

    FocusScope.of(context).unfocus();

    setState(() {
      _chargement = true;
      _messageErreur = '';
      _resultats = [];
      _rechercheEffectuee = true;
    });

    try {
      List<Lieu> lieux = await _service.rechercherLieu(saisie);

      if (!mounted) {
        return;
      }

      setState(() {
        _resultats = lieux;
        _chargement = false;
      });
    } catch (erreur) {
      if (!mounted) {
        return;
      }

      setState(() {
        _messageErreur = 'Impossible de récupérer les lieux. Réessayez.';
        _chargement = false;
      });
    }
  }

  void _selectionnerLieu(Lieu lieu) {
    setState(() {
      _lieuSelectionne = lieu;
    });

    LatLng position = LatLng(lieu.latitude, lieu.longitude);

    _controleurCarte.move(position, 13.0);
  }

  Future<void> _selectionnerParCarte(LatLng position) async {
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
      );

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
    }

    if (_messageErreur.isNotEmpty) {
      return Center(
        child: Text(
          _messageErreur,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.red),
        ),
      );
    }

    if (!_rechercheEffectuee) {
      return const Center(child: Text('Saisissez une ville ou une adresse.'));
    }

    if (_resultats.isEmpty) {
      return const Center(child: Text('Aucun lieu trouvé.'));
    }

    return ListView.builder(
      itemCount: _resultats.length,
      itemBuilder: (context, index) {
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

  Widget _afficherCarte() {
    return FlutterMap(
      mapController: _controleurCarte,
      options: MapOptions(
        initialCenter: _centreCarte,
        initialZoom: 12.0,
        onLongPress: (positionEcran, positionCarte) {
          _selectionnerParCarte(positionCarte);
        },
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.projet_climat_energie_solaire',
        ),
        if (_lieuSelectionne != null)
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
        RichAttributionWidget(
          attributions: [TextSourceAttribution('OpenStreetMap contributors')],
        ),
      ],
    );
  }

  Widget _afficherLieuSelectionne() {
    if (_lieuSelectionne == null) {
      return const Text('Aucun lieu sélectionné', textAlign: TextAlign.center);
    }

    Lieu lieu = _lieuSelectionne!;

    return Card(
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

  void _confirmerLieu() {
    if (_lieuSelectionne != null && !_chargement) {
      Navigator.pop(context, _lieuSelectionne);
    }
  }

  @override
  void dispose() {
    _controleur.dispose();
    _controleurCarte.dispose();
    _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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

            ElevatedButton(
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
