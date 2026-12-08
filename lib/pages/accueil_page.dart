import 'package:flutter/material.dart';

import '../models/lieu.dart';
import 'lieu_page.dart';

import '../services/favoris_service.dart';
import 'favoris_page.dart';

import 'package:http/http.dart' as http;

import '../services/power_service.dart';
import 'climat_page.dart';

import 'solaire_page.dart';
import '../services/firms_service.dart';
import 'feux_page.dart';

import '../services/cre_service.dart';
import 'rentabilite_page.dart';

class AccueilPage extends StatefulWidget {
  const AccueilPage({super.key});

  @override
  State<AccueilPage> createState() {
    return _AccueilPageState();
  }
}

class _AccueilPageState extends State<AccueilPage> {
  final http.Client _client = http.Client();

  late PowerService _powerService;

  late FirmsService _firmsService;

  late CreService _creService;

  int _indicePage = 0;
  Lieu? _lieuActuel;

  final FavorisService _favorisService = FavorisService();

  List<Lieu> _favoris = [];

  bool _chargementFavoris = true;

  final List<String> _titres = [
    'Réchauffement climatique',
    'Production solaire',
    'Rentabilité financière',
    'Détection des feux',
  ];

  @override
  void initState() {
    super.initState();

    _powerService = PowerService(_client);
    const String cleApi = String.fromEnvironment('FIRMS_MAP_KEY');
    _firmsService = FirmsService(_client, cleApi);
    _creService = CreService(_client);
    _chargerFavoris();
  }

  Future<void> _chargerFavoris() async {
    setState(() {
      _chargementFavoris = true;
    });

    try {
      List<Lieu> favoris = await _favorisService.chargerFavoris();

      if (!mounted) {
        return;
      }

      setState(() {
        _favoris = favoris;
        _chargementFavoris = false;
      });
    } catch (erreur) {
      if (!mounted) {
        return;
      }

      setState(() {
        _chargementFavoris = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de charger les favoris.')),
      );
    }
  }

  void _changerPage(int indice) {
    setState(() {
      _indicePage = indice;
    });
  }

  Future<void> _choisirLieu() async {
    Lieu? lieu = await Navigator.push<Lieu>(
      context,
      MaterialPageRoute<Lieu>(
        builder: (context) {
          return const LieuPage();
        },
      ),
    );

    if (!mounted) {
      return;
    }

    if (lieu != null) {
      setState(() {
        _lieuActuel = lieu;
      });
    }
  }

  Future<void> _ouvrirFavoris() async {
    if (_chargementFavoris) {
      return;
    }

    Lieu? lieu = await Navigator.push<Lieu>(
      context,
      MaterialPageRoute<Lieu>(
        builder: (context) {
          return const FavorisPage();
        },
      ),
    );

    if (!mounted) {
      return;
    }

    if (lieu != null) {
      setState(() {
        _lieuActuel = lieu;
      });
    }

    await _chargerFavoris();
  }

  bool _lieuActuelEstFavori() {
    if (_lieuActuel == null) {
      return false;
    }

    return _favorisService.estFavori(_lieuActuel!, _favoris);
  }

  Future<void> _modifierFavori() async {
    if (_lieuActuel == null || _chargementFavoris) {
      return;
    }

    Lieu lieu = _lieuActuel!;

    setState(() {
      _chargementFavoris = true;
    });

    try {
      List<Lieu> favoris = await _favorisService.chargerFavoris();

      if (_favorisService.estFavori(lieu, favoris)) {
        await _favorisService.supprimerFavori(lieu);
      } else {
        await _favorisService.ajouterFavori(lieu);
      }

      if (!mounted) {
        return;
      }

      await _chargerFavoris();
    } catch (erreur) {
      if (!mounted) {
        return;
      }

      setState(() {
        _chargementFavoris = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de modifier les favoris.')),
      );
    }
  }

  Widget _afficherBoutonFavori() {
    IconData icone = Icons.star_border;
    String description = 'Ajouter aux favoris';

    if (_lieuActuelEstFavori()) {
      icone = Icons.star;
      description = 'Retirer des favoris';
    }

    return IconButton(
      icon: Icon(icone, color: Colors.amber),
      tooltip: description,
      onPressed: _chargementFavoris ? null : _modifierFavori,
    );
  }

  Widget _afficherLieuActuel() {
    if (_lieuActuel == null) {
      return Card(
        child: ListTile(
          leading: const Icon(Icons.location_off),
          title: const Text('Aucun lieu sélectionné'),
          subtitle: const Text('Choisissez un lieu pour commencer'),
          trailing: const Icon(Icons.chevron_right),
          onTap: _choisirLieu,
        ),
      );
    }

    Lieu lieu = _lieuActuel!;

    return Card(
      child: ListTile(
        leading: const Icon(Icons.location_on, color: Colors.green),
        title: Text(lieu.nom),
        subtitle: Text(
          lieu.nomComplet,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _afficherBoutonFavori(),
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Modifier le lieu',
              onPressed: _choisirLieu,
            ),
          ],
        ),
        onTap: _choisirLieu,
      ),
    );
  }

  Widget _afficherPage() {
    if (_indicePage == 0) {
      return ClimatPage(
        key: ObjectKey(_lieuActuel),
        lieu: _lieuActuel,
        service: _powerService,
      );
    }

    if (_indicePage == 1) {
      return SolairePage(
        key: ObjectKey(_lieuActuel),
        lieu: _lieuActuel,
        service: _powerService,
      );
    }

    if (_indicePage == 2) {
      return RentabilitePage(
        key: ObjectKey(_lieuActuel),
        lieu: _lieuActuel,
        powerService: _powerService,
        creService: _creService,
      );
    }

    if (_indicePage == 3) {
      return FeuxPage(
        key: ObjectKey(_lieuActuel),
        lieu: _lieuActuel,
        service: _firmsService,
      );
    }
    return Center(
      child: Text(_titres[_indicePage], style: const TextStyle(fontSize: 20)),
    );
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Climat et énergie solaire')),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.green),
              child: Text(
                'Climat et énergie solaire',
                style: TextStyle(color: Colors.white, fontSize: 22),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.location_on),
              title: const Text('Choisir un lieu'),
              onTap: () {
                Navigator.pop(context);

                _choisirLieu();
              },
            ),
            ListTile(
              leading: const Icon(Icons.star),
              title: const Text('Mes favoris'),
              onTap: () {
                Navigator.pop(context);

                _ouvrirFavoris();
              },
            ),
            const Divider(),
            const ListTile(
              leading: Icon(Icons.info),
              title: Text('À propos'),
              enabled: false,
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: _afficherLieuActuel(),
                ),
                _afficherPage(),
              ],
            ),
          ),
        ),
      ),      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _indicePage,
        onTap: _changerPage,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.thermostat),
            label: 'Climat',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.wb_sunny), label: 'Solaire'),
          BottomNavigationBarItem(
            icon: Icon(Icons.calculate),
            label: 'Rentabilité',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.local_fire_department),
            label: 'Feux',
          ),
        ],
      ),
    );
  }
}
