// Ce fichier contient la page qui affiche les températures annuelles et le réchauffement climatique pour un lieu donné
import 'package:flutter/material.dart';

import '../models/lieu.dart';
import '../services/power_service.dart';

import '../models/temperature_annuelle.dart';
import '../utils/calcul_climat.dart';

import 'package:fl_chart/fl_chart.dart';

class ClimatPage extends StatefulWidget {
  final Lieu? lieu;
  final PowerService service;

  const ClimatPage({super.key, required this.lieu, required this.service});
  //super.key est utilisé pour passer la clé de l'objet ClimatPage à son parent (StatefulWidget)

  @override
  State<ClimatPage> createState() { //création de l'état de la page ClimatPage
    return _ClimatPageState();
  }
}

class _ClimatPageState extends State<ClimatPage> {
  List<TemperatureAnnuelle> _temperatures = [];

  bool _chargement = false;

  String _messageErreur = '';

  double _rechauffement = 0.0;

  bool _afficherGraphique = false;

  bool _enFahrenheit = false;

  String _obtenirUnite() {
    if (_enFahrenheit) {
      return '°F';
    } else {
      return '°C';
    }
  }

  double _obtenirTemperature(double temperature) {
    if (_enFahrenheit) {
      return convertirEnFahrenheit(temperature);
    } else {
      return temperature;
    }
  }

  @override
  void initState() {
    super.initState();
    _chargerTemperatures();
  }

  Future<void> _chargerTemperatures() async {
    if (widget.lieu == null) { //si aucun lieu n'est sélectionné
      return;
    }

    setState(() {
      _chargement = true;
      _messageErreur = '';
    });

    try {
      List<TemperatureAnnuelle> temperatures = await widget.service
          .recupererTemperatures(widget.lieu!); 
          //widget.service et widget.lieu car ces attributs sont déclarés dans la classe ClimatPage, alors que nous sommes dans la classe _ClimatPageState.

      double rechauffement = calculerRechauffement(temperatures);

      if (!mounted) {
        return;
      }

      setState(() {
        _temperatures = temperatures;
        _rechauffement = rechauffement;
        _chargement = false;
      });

      if (widget.service.cacheUtilise) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Données récupérées depuis le cache'),
            duration: Duration(seconds: 2),
          ),
        );
      }//si les données sont récupérées depuis le cache, on affiche un message à l'utilisateur pour l'informer
    } catch (erreur) {
      if (!mounted) {
        return;
      }

      setState(() {
        _messageErreur = 'Impossible de récupérer les températures.';
        _chargement = false;
      });
    }
  }

  Widget _afficherRechauffement() {
    Color couleur = Colors.grey;
    String signe = '';

    double rechauffementAffiche = _rechauffement;

    if (_enFahrenheit) {
      rechauffementAffiche = convertirDifferenceEnFahrenheit(_rechauffement);
    }

    if (_rechauffement > 0) {
      couleur = Colors.orange;
      signe = '+';
    } else if (_rechauffement < 0) {
      couleur = Colors.blue;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16), //ajout d'un padding de 16 pixels autour du contenu de la carte
        child: Column(
          children: [
            const Text(
              'Évolution de la température',
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              '$signe${rechauffementAffiche.toStringAsFixed(2)} ${_obtenirUnite()}', //toStringAsFixed(2) pour afficher la température avec 2 décimales
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: couleur,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Comparaison de ${_temperatures.first.annee}'
              '–${_temperatures.first.annee + 9}'
              ' et ${_temperatures.last.annee - 9}'
              '–${_temperatures.last.annee}',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _afficherTemperatures() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(), //pour que le GridView ne soit pas scrollable et qu'il s'adapte à la taille de son contenu
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(//pour définir la disposition des éléments dans le GridView
        maxCrossAxisExtent: 160,//pour que chaque élément du GridView ait une largeur maximale de 160 pixels
        mainAxisExtent: 90,
      ),
      itemCount: _temperatures.length, //pour définir le nombre d'éléments dans le GridView en fonction de la longueur de la liste des températures
      itemBuilder: (context, index) {
        TemperatureAnnuelle donnee = _temperatures[index];
        double temperature = _obtenirTemperature(donnee.temperature);

        return Card(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${donnee.annee}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                '${temperature.toStringAsFixed(2)} ${_obtenirUnite()}',
                style: const TextStyle(fontSize: 18),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _afficherChoixAffichage() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center, //pour centrer les boutons horizontalement
      children: [
        ElevatedButton.icon(
          onPressed: () {
            setState(() {
              _afficherGraphique = false;
            });
          },
          icon: const Icon(Icons.grid_view),
          label: const Text('Cartes'),
        ),
        const SizedBox(width: 12),
        ElevatedButton.icon(
          onPressed: () {
            setState(() {
              _afficherGraphique = true;
            });
          },
          icon: const Icon(Icons.show_chart),
          label: const Text('Graphique'),
        ),
      ],
    );
  }

  Widget _construireGraphique() {
    List<FlSpot> points = [];

    for (TemperatureAnnuelle donnee in _temperatures) {
      double temperature = _obtenirTemperature(donnee.temperature);

      FlSpot point = FlSpot(donnee.annee.toDouble(), temperature);
      //FlSpot est une classe de la bibliothèque fl_chart qui représente un point sur le graphique avec les coordonnées x et y

      points.add(point);
    }

    return SizedBox(
      height: 400,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: LineChart(
          LineChartData(
            lineBarsData: [
              LineChartBarData(
                spots: points,
                color: Colors.green,
                barWidth: 2,
                isCurved: false,
                dotData: const FlDotData(show: false),
              ),
            ],
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              bottomTitles: AxisTitles(
                axisNameWidget: const Text('Années'),
                axisNameSize: 22,
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: 10,
                  reservedSize: 30,
                  getTitlesWidget: (value, meta) {
                    return Text(
                      value.toInt().toString(),
                      style: const TextStyle(fontSize: 10),
                    );
                  },
                ),
              ),
              leftTitles: AxisTitles(
                axisNameWidget: Text('Température (${_obtenirUnite()})'),
                axisNameSize: 22,
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 45,
                  interval: 1,
                  minIncluded: false,
                  maxIncluded: false,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _afficherDonnees() {
    if (_afficherGraphique) {
      return _construireGraphique();
    } else {
      return _afficherTemperatures();
    }
  }

  Widget _afficherChoixUnite() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text('Unité :'),
        const SizedBox(width: 12),
        ChoiceChip(
          label: const Text('°C'),
          selected: !_enFahrenheit,
          onSelected: (selection) {
            setState(() {
              _enFahrenheit = false;
            });
          },
        ),
        const SizedBox(width: 8),
        ChoiceChip(
          label: const Text('°F'),
          selected: _enFahrenheit,
          onSelected: (selection) {
            setState(() {
              _enFahrenheit = true;
            });
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.lieu == null) {
      return const Center(child: Text('Choisissez un lieu pour commencer.'));
    }

    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_messageErreur.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_messageErreur, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _chargerTemperatures,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }

    if (_temperatures.isEmpty) {
      return const Center(child: Text('Aucune température disponible.'));
    }

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          const Text(
            'Réchauffement climatique',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _afficherChoixUnite(),
          const SizedBox(height: 8),
          _afficherRechauffement(),
          const SizedBox(height: 8),
          _afficherChoixAffichage(),
          const SizedBox(height: 8),
          const Text(
            'Températures moyennes annuelles',
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 8),
          _afficherDonnees(),
          const SizedBox(height: 8),
          const Text(
            'Source : NASA POWER — T2M',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
