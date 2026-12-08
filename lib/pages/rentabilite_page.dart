import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/ensoleillement_mensuel.dart';
import '../models/lieu.dart';
import '../models/tarif_electricite.dart';
import '../services/cre_service.dart';
import '../services/power_service.dart';
import '../utils/calcul_rentabilite.dart';
import '../utils/calcul_solaire.dart';
import '../utils/constantes.dart';

class RentabilitePage extends StatefulWidget {
  final Lieu? lieu;
  final PowerService powerService;
  final CreService creService;

  const RentabilitePage({
    super.key,
    required this.lieu,
    required this.powerService,
    required this.creService,
  });

  @override
  State<RentabilitePage> createState() {
    return _RentabilitePageState();
  }
}

class _RentabilitePageState extends State<RentabilitePage> {
  List<EnsoleillementMensuel> _ensoleillement = [];
  TarifElectricite? _tarif;
  bool _chargement = false;
  String _messageErreur = '';

  double _puissanceKwc = 3.0;
  late double _coutInstallation;
  bool _coutPersonnalise = false;
  double _tauxAutoconsommation = 0.5;
  double _hausseAnnuellePrix = 0.0;

  final TextEditingController _controleurPuissance = TextEditingController();
  final TextEditingController _controleurCout = TextEditingController();

  @override
  void initState() {
    // Prépare la page au moment où elle s'ouvre.
    // Flutter l'appelle une seule fois. On calcule le coût de départ (prix de
    // référence pour 3 kWc), on remplit les champs Puissance et Coût, puis on
    // lance le chargement des données.
    // Reçoit : rien. Renvoie : rien. Elle appelle prixInstallationReference
    // puis _chargerDonnees.
    super.initState();
    _coutInstallation = prixInstallationReference(_puissanceKwc);
    _controleurPuissance.text = _puissanceKwc.toStringAsFixed(0);
    _controleurCout.text = _coutInstallation.toStringAsFixed(0);
    _chargerDonnees();
  }

  @override
  void dispose() {
    // Nettoie la page au moment où elle se ferme.
    // Flutter l'appelle une seule fois. On libère les contrôleurs des deux
    // champs de saisie pour qu'ils ne restent pas en mémoire.
    // Reçoit : rien. Renvoie : rien.
    _controleurPuissance.dispose();
    _controleurCout.dispose();
    super.dispose();
  }

  Future<void> _chargerDonnees() async {
    // Charge les deux données dont la page a besoin : le soleil et le prix du kWh.
    // S'il n'y a pas de lieu, elle s'arrête. Sinon elle affiche le rond de
    // chargement, attend le soleil (NASA) puis le tarif (CRE), et range les
    // résultats. En cas d'erreur, elle prépare le message d'erreur.
    // Reçoit : rien en paramètre. Appelée par initState et par le bouton
    // Réessayer. Les données viennent de recupererEnsoleillement (PowerService)
    // et de recupererTarifBase (CreService).
    // Renvoie : rien. Elle range les résultats dans _ensoleillement et _tarif,
    // que build utilise.
    if (widget.lieu == null) {
      return;
    }

    setState(() {
      _chargement = true;
      _messageErreur = '';
    });

    try {
      List<EnsoleillementMensuel> ensoleillement =
          await widget.powerService.recupererEnsoleillement(widget.lieu!);
      bool cacheSoleil = widget.powerService.cacheUtilise;

      TarifElectricite tarif = await widget.creService.recupererTarifBase();
      bool cacheTarif = widget.creService.cacheUtilise;

      if (!mounted) {
        return;
      }

      setState(() {
        _ensoleillement = ensoleillement;
        _tarif = tarif;
        _chargement = false;
      });

      if (cacheSoleil && cacheTarif) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Données récupérées depuis le cache'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (erreur) {
      if (!mounted) {
        return;
      }

      setState(() {
        _messageErreur = 'Impossible de récupérer les données.';
        _chargement = false;
      });
    }
  }

  String _formater(double nombre, int decimales) {
    // Écrit un nombre à la française.
    // On garde le nombre de décimales demandé, puis on remplace le point par
    // une virgule. Exemple : 0.2001 devient 0,2001.
    // Reçoit : de build, le nombre et le nombre de décimales voulu.
    // Renvoie : le texte à build, qui l'affiche.
    return nombre.toStringAsFixed(decimales).replaceAll('.', ',');
  }

  Widget _construireGraphique(List<double> cumules) {
    // Dessine le graphique de rentabilité, année par année.
    // La ligne verte montre les gains cumulés. La ligne rouge en pointillés
    // montre le coût de l'installation. L'endroit où elles se croisent
    // correspond au temps de retour.
    // Reçoit : de build, la liste calculée par gainsCumules.
    // Renvoie : le graphique à build, qui l'affiche dans la page.
    List<FlSpot> pointsGains = [];
    List<FlSpot> pointsCout = [];

    for (int i = 0; i < cumules.length; i++) {
      pointsGains.add(FlSpot((i + 1).toDouble(), cumules[i]));
      pointsCout.add(FlSpot((i + 1).toDouble(), _coutInstallation));
    }

    return SizedBox(
      height: 300,
      child: LineChart(
        LineChartData(
          lineBarsData: [
            LineChartBarData(
              spots: pointsGains,
              color: Colors.green,
              barWidth: 3,
              dotData: const FlDotData(show: false),
            ),
            LineChartBarData(
              spots: pointsCout,
              color: Colors.red,
              barWidth: 2,
              dashArray: [6, 4],
              dotData: const FlDotData(show: false),
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (pointsTouches) {
                List<LineTooltipItem> lignes = [];

                for (LineBarSpot point in pointsTouches) {
                  String nom = 'Gains';
                  Color couleur = Colors.green;

                  if (point.barIndex == 1) {
                    nom = 'Coût';
                    couleur = Colors.red;
                  }

                  lignes.add(
                    LineTooltipItem(
                      '$nom : ${point.y.toStringAsFixed(0)} €',
                      TextStyle(color: couleur, fontWeight: FontWeight.bold),
                    ),
                  );
                }

                return lignes;
              },
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: const AxisTitles(
              axisNameWidget: Text('Années'),
              sideTitles: SideTitles(
                showTitles: true,
                interval: 5,
                reservedSize: 28,
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 52,
                minIncluded: false,
                maxIncluded: false,
                getTitlesWidget: (value, meta) {
                  return Text(
                    '${value.toInt()} €',
                    style: const TextStyle(fontSize: 10),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Construit ce qui s'affiche dans l'onglet Rentabilité.
    // Elle choisit quoi montrer : un message s'il n'y a pas de lieu, le rond de
    // chargement, l'erreur avec le bouton Réessayer, ou bien les résultats.
    // Pour les résultats, elle calcule la production, les gains et le temps de
    // retour, puis affiche les champs, les curseurs, le graphique et
    // l'explication.
    // Reçoit : le lieu donné par AccueilPage et les données rangées par
    // _chargerDonnees. Elle appelle productionMensuelle, productionAnnuelle,
    // gainsAnnuels, tempsDeRetour et gainsCumules.
    // Renvoie : l'écran à Flutter, qui l'affiche dans AccueilPage. Flutter la
    // rappelle après chaque setState.
    if (widget.lieu == null) {
      return const Center(child: Text('Choisissez un lieu pour commencer.'));
    }

    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_messageErreur.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_messageErreur),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _chargerDonnees,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }

    if (_ensoleillement.isEmpty || _tarif == null) {
      return const Center(child: Text('Aucune donnée disponible.'));
    }

    double production = productionAnnuelle(
      productionMensuelle(_puissanceKwc, _ensoleillement),
    );

    List<double> gains = gainsAnnuels(
      productionAnnuelle: production,
      prixKwh: _tarif!.prixKwhTtc,
      tauxAutoconsommation: _tauxAutoconsommation,
      hausseAnnuellePrix: _hausseAnnuellePrix,
    );

    double? retour = tempsDeRetour(gains, _coutInstallation);

    String texteRetour;
    if (retour == null) {
      texteRetour = 'Pas rentable en $dureeEtudeAnnees ans';
    } else {
      texteRetour = 'Remboursé en ${_formater(retour, 1)} ans';
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controleurPuissance,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Puissance de l\'installation (kWc)',
              border: OutlineInputBorder(),
            ),
            onChanged: (texte) {
              double? valeur = double.tryParse(texte.replaceAll(',', '.'));
              if (valeur != null && valeur > 0) {
                setState(() {
                  _puissanceKwc = valeur;
                  if (!_coutPersonnalise) {
                    _coutInstallation = prixInstallationReference(valeur);
                    _controleurCout.text = _coutInstallation.toStringAsFixed(0);
                  }
                });
              }
            },
          ),
          const SizedBox(height: 8),
          Text('Production estimée : ${production.toStringAsFixed(0)} kWh par an'),
          Text(
            'Prix de l\'électricité : ${_formater(_tarif!.prixKwhTtc, 4)} €/kWh '
            '(tarif Base ${_tarif!.puissanceSouscriteKva} kVA)',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controleurCout,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Coût de votre devis (€)',
              helperText:
                  'Référence : ${prixInstallationParKwc.toStringAsFixed(0)} € par kWc',
              border: const OutlineInputBorder(),
            ),
            onChanged: (texte) {
              double? valeur = double.tryParse(texte.replaceAll(',', '.'));
              if (valeur != null && valeur > 0) {
                setState(() {
                  _coutInstallation = valeur;
                  _coutPersonnalise = true;
                });
              }
            },
          ),
          const SizedBox(height: 16),
          Text(
            'Part autoconsommée : ${(_tauxAutoconsommation * 100).round()} %',
          ),
          Slider(
            value: _tauxAutoconsommation,
            min: 0,
            max: 1,
            divisions: 20,
            onChanged: (valeur) {
              setState(() {
                _tauxAutoconsommation = valeur;
              });
            },
          ),
          Text(
            'Hausse du prix de l\'électricité : '
            '${_formater(_hausseAnnuellePrix * 100, 1)} % par an',
          ),
          Slider(
            value: _hausseAnnuellePrix,
            min: 0,
            max: 0.05,
            divisions: 10,
            onChanged: (valeur) {
              setState(() {
                _hausseAnnuellePrix = valeur;
              });
            },
          ),
          const SizedBox(height: 8),
          Text(
            'Gain la première année : ${gains.first.toStringAsFixed(0)} €',
            style: const TextStyle(fontSize: 18),
          ),
          Text(texteRetour, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 16),
          const Text('Gains cumulés (vert) et coût de l\'installation (rouge)'),
          const SizedBox(height: 8),
          _construireGraphique(gainsCumules(gains)),
          const SizedBox(height: 16),
          ExpansionTile(
            title: const Text('Comment est calculé ce résultat ?'),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            childrenPadding: const EdgeInsets.all(12),
            children: [
              const Text(
                'Gain de l\'année = production × (part autoconsommée × prix du kWh '
                '+ part revendue × tarif de rachat).',
              ),
              const SizedBox(height: 8),
              Text(
                'La production baisse de ${_formater(degradationAnnuelle * 100, 1)} % '
                'par an (usure des panneaux). Le prix du kWh augmente selon la '
                'hausse choisie.',
              ),
              const SizedBox(height: 8),
              Text(
                'Tarif de rachat du surplus : ${_formater(tarifRachatSurplus, 3)} €/kWh '
                '(arrêté du 1er juin 2026).',
              ),
              const SizedBox(height: 8),
              const Text(
                'Le temps de retour est le moment où les gains cumulés '
                'dépassent le coût de l\'installation.',
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Sources : CRE (tarif réglementé Base, via data.gouv.fr), '
            'NASA POWER, photovoltaique.info.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
