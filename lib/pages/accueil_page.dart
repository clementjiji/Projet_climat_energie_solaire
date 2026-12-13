//ce fichier contient la page d'accueil de l'application qui permet de naviguer entre les différentes fonctionnalités 
//(climat, solaire, rentabilité, feux) et de gérer le lieu actuel et les favoris

import 'package:flutter/material.dart';

import '../models/lieu.dart';
import 'lieu_page.dart';

import '../services/favoris_service.dart';
import 'favoris_page.dart';

import 'package:http/http.dart' as http; //pour effectuer des requêtes HTTP vers les API externes (Power et FIRMS)

import '../services/power_service.dart';
import 'climat_page.dart';

import '../services/firms_service.dart';
import 'feux_page.dart';
import 'solaire_page.dart';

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
  final http.Client _client = http.Client(); //client HTTP pour effectuer les requêtes vers les API externes (Power et FIRMS)

  late PowerService _powerService; 
  //instance de PowerService pour accéder aux méthodes de récupération des données climatiques et solaires depuis l'API Power

  late FirmsService _firmsService;
  //instance de FirmsService pour accéder aux méthodes de récupération des données de détection des feux depuis l'API FIRMS

  late CreService _creService;
  //instance de CreService pour accéder aux méthodes de récupération des données de rentabilité financière depuis l'API CRE
  int _indicePage = 0;
  Lieu? _lieuActuel; //pour avoir un lieu commun à toutes les pages (climat, solaire, rentabilité, feux) et pouvoir le modifier depuis la page d'accueil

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
  void initState() { //pour initialiser les services et charger les favoris au démarrage de l'application
    super.initState();

    _powerService = PowerService(_client);
    const String cleApi = String.fromEnvironment('FIRMS_MAP_KEY'); //récupération de la clé API FIRMS depuis les variables d'environnement (au lancement de l'app) pour sécuriser l'accès à l'API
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
      MaterialPageRoute<Lieu>( //navigation vers la page de sélection du lieu (LieuPage) et récupération du lieu sélectionné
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
    //vérification si le lieu actuel est présent dans la liste des favoris en utilisant la méthode estFavori de FavorisService
  }

  Future<void> _modifierFavori() async { //ajout ou suppression du lieu actuel dans les favoris en fonction de sa présence dans la liste des favoris  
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

    if (_lieuActuelEstFavori()) {//si le lieu actuel est déjà un favori, on change l'icône et la description du bouton pour permettre de le retirer des favoris
      icone = Icons.star;
      description = 'Retirer des favoris';
    }

    return IconButton(
      icon: Icon(icone, color: Colors.amber),
      tooltip: description,
      onPressed: _chargementFavoris ? null : _modifierFavori,
    );
  }

  Widget _afficherLieuActuel() {//affichage du lieu actuel sélectionné par l'utilisateur ou un message invitant à choisir un lieu si aucun n'est sélectionné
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
        leading: const Icon(Icons.location_on, color: Colors.green), //icône indiquant que le lieu est sélectionné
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
        service: _powerService, //passage de l'instance de PowerService à la page ClimatPage pour récupérer les données climatiques depuis l'API Power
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
      child: Text(_titres[_indicePage], style: const TextStyle(fontSize: 20)), //affichage du titre de la page si aucune page spécifique n'est sélectionnée 
    );
  }

  @override
  void dispose() { //fermeture du client HTTP pour libérer les ressources utilisées par l'application
    _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Climat et énergie solaire')),
      drawer: Drawer( //menu latéral pour accéder aux différentes fonctionnalités de l'application (choix du lieu, favoris, à propos)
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
              leading: const Icon(Icons.location_on), //icône indiquant que l'utilisateur peut choisir un lieu
              title: const Text('Choisir un lieu'),
              onTap: () {
                Navigator.pop(context); //fermeture du drawer avant de naviguer vers la page de sélection du lieu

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
      ),
      bottomNavigationBar: BottomNavigationBar( //barre de navigation en bas de l'écran pour naviguer entre les différentes pages (climat, solaire, rentabilité, feux)
        type: BottomNavigationBarType.fixed,
        currentIndex: _indicePage,
        onTap: _changerPage,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.thermostat), //icône indiquant que la page affiche les données climatiques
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
