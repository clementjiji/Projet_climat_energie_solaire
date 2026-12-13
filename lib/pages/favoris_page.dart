//ce fichier contient la page qui affiche la liste des favoris de l'utilisateur et permet de les gérer (ajout, suppression, sélection)

import 'package:flutter/material.dart';

import '../models/lieu.dart';
import '../services/favoris_service.dart'; //pour accéder aux données des favoris stockées localement sur l'appareil (SharedPreferences)

class FavorisPage extends StatefulWidget {
  const FavorisPage({super.key});

  @override
  State<FavorisPage> createState() {
    return _FavorisPageState();
  }
}

class _FavorisPageState extends State<FavorisPage> {
  final FavorisService _service = FavorisService();
  //instance de FavorisService pour accéder aux méthodes de gestion des favoris (sauvegarde, chargement, suppression, etc.)

  List<Lieu> _favoris = []; //liste des favoris chargée depuis SharedPreferences

  bool _chargement = true;

  String _messageErreur = '';
  Future<void> _chargerFavoris() async {
    setState(() {
      _chargement = true;
      _messageErreur = '';
    });

    try {
      List<Lieu> favoris = await _service.chargerFavoris();

      if (!mounted) {
        return;
      }

      setState(() {
        _favoris = favoris;
        _chargement = false;
      });
    } catch (erreur) {
      if (!mounted) {
        return;
      }

      setState(() {
        _messageErreur = 'Impossible de charger les favoris.';
        _chargement = false;
      });
    }
  }

  @override
  void initState() { 
    super.initState();

    _chargerFavoris();
  }

  Future<void> _supprimerFavori(Lieu lieu) async {
    if (_chargement) {
      return;
    }

    setState(() {
      _chargement = true;
      _messageErreur = '';
    });

    try {
      await _service.supprimerFavori(lieu);

      if (!mounted) {
        return;
      }

      await _chargerFavoris();
    } catch (erreur) {
      if (!mounted) {
        return;
      }

      setState(() {
        _messageErreur = 'Impossible de supprimer le favori.';
        _chargement = false;
      });
    }
  }

  void _selectionnerFavori(Lieu lieu) {
    Navigator.pop(context, lieu); //retourne le lieu sélectionné à la page précédente (AccueilPage) pour l'utiliser dans l'application
  }

  Widget _afficherFavoris() {
    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_messageErreur.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_messageErreur, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _chargerFavoris,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }

    if (_favoris.isEmpty) {
      return const Center(child: Text('Aucun favori enregistré.'));
    }

    return ListView.builder( //affichage de la liste des favoris dans un ListView
      itemCount: _favoris.length,
      itemBuilder: (context, index) {
        Lieu lieu = _favoris[index];

        return Card(
          child: ListTile(
            leading: const Icon(Icons.star, color: Colors.amber),
            title: Text(lieu.nom),
            subtitle: Text(lieu.nomComplet),
            onTap: () {
              _selectionnerFavori(lieu);
            },
            trailing: IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              tooltip: 'Supprimer le favori',
              onPressed: () {
                _supprimerFavori(lieu);
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) { //construction de l'interface utilisateur de la page des favoris
    return Scaffold(
      appBar: AppBar(title: const Text('Mes favoris')),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: _afficherFavoris(),
      ),
    );
  }
}
