import 'package:flutter/material.dart';

import '../models/lieu.dart';
import 'lieu_page.dart';

class AccueilPage extends StatefulWidget {
  const AccueilPage({super.key});

  @override
  State<AccueilPage> createState() {
    return _AccueilPageState();
  }
}

class _AccueilPageState extends State<AccueilPage> {
  int _indicePage = 0;
  Lieu? _lieuActuel;

  final List<String> _titres = [
    'Réchauffement climatique',
    'Production solaire',
    'Rentabilité financière',
    'Détection des feux',
  ];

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
        trailing: const Icon(Icons.edit),
        onTap: _choisirLieu,
      ),
    );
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
            const ListTile(
              leading: Icon(Icons.star),
              title: Text('Mes favoris'),
              enabled: false,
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
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: _afficherLieuActuel(),
          ),
          Expanded(
            child: Center(
              child: Text(
                _titres[_indicePage],
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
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
