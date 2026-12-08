import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/ensoleillement_mensuel.dart';
import '../models/lieu.dart';
import '../services/power_service.dart';
import '../utils/calcul_solaire.dart';
import '../utils/constantes.dart';

class SolairePage extends StatefulWidget {
  final Lieu? lieu;
  final PowerService service;

  const SolairePage({super.key, required this.lieu, required this.service});

  @override
  State<SolairePage> createState() {
    return _SolairePageState();
  }
}

class _SolairePageState extends State<SolairePage> {
  List<EnsoleillementMensuel> _ensoleillement = [];
  bool _chargement = false;
  String _messageErreur = '';
  double _puissanceKwc = 3.0;
  final TextEditingController _controleurPuissance = TextEditingController();
  final TextEditingController _controleurSurface = TextEditingController();

  @override
  void initState() {
    // Prépare la page au moment où elle s'ouvre.
    // Flutter l'appelle une seule fois. On en profite pour lancer tout de suite
    // le chargement du soleil pour le lieu choisi.
    // Reçoit : rien. Renvoie : rien. Elle appelle _chargerEnsoleillement.
    super.initState();
    _chargerEnsoleillement();
  }

  @override
  void dispose() {
    // Nettoie la page au moment où elle se ferme.
    // Flutter l'appelle une seule fois. On libère les contrôleurs des deux
    // champs de saisie pour qu'ils ne restent pas en mémoire.
    // Reçoit : rien. Renvoie : rien.
    _controleurPuissance.dispose();
    _controleurSurface.dispose();
    super.dispose();
  }

  Future<void> _chargerEnsoleillement() async {
    // Charge le soleil du lieu choisi.
    // S'il n'y a pas de lieu, elle s'arrête. Sinon elle affiche le rond de
    // chargement, attend la réponse du service, puis range les données. Si le
    // cache a servi, elle affiche un message. En cas d'erreur, elle prépare le
    // message d'erreur.
    // Reçoit : rien en paramètre. Appelée par initState et par le bouton
    // Réessayer. Les données viennent de recupererEnsoleillement (PowerService).
    // Renvoie : rien. Elle range les 12 mois dans _ensoleillement, que build utilise.
    if (widget.lieu == null) {
      return;
    }

    setState(() {
      _chargement = true;
      _messageErreur = '';
    });

    try {
      List<EnsoleillementMensuel> ensoleillement =
          await widget.service.recupererEnsoleillement(widget.lieu!);

      if (!mounted) {
        return;
      }

      setState(() {
        _ensoleillement = ensoleillement;
        _chargement = false;
      });

      if (widget.service.cacheUtilise) {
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
        _messageErreur = 'Impossible de récupérer l\'ensoleillement.';
        _chargement = false;
      });
    }
  }
  

  Widget _construireGraphique(List<double> mensuelle) {
    // Dessine le graphique en barres de la production mois par mois.
    // On crée une barre par mois, dont la hauteur est la production en kWh.
    // En bas on affiche la première lettre du mois, à gauche les kWh.
    // Reçoit : de build, la liste calculée par productionMensuelle.
    // Renvoie : le graphique à build, qui l'affiche dans la page.
    const lettresMois = ['J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];

    List<BarChartGroupData> barres = [];

    for (int i = 0; i < 12; i++) {
      barres.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(toY: mensuelle[i], color: Colors.orange, width: 14),
          ],
        ),
      );
    }

    return SizedBox(
      height: 300,
      child: BarChart(
        BarChartData(
          barGroups: barres,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (groupe, indexGroupe, barre, indexBarre) {
                return BarTooltipItem(
                  '${barre.toY.toStringAsFixed(0)} kWh',
                  const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                );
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
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  return Text(lettresMois[value.toInt()]);
                },
              ),
            ),
            leftTitles: AxisTitles(
              axisNameWidget: const Text('kWh'),
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                maxIncluded: false,
                getTitlesWidget: (value, meta) {
                  return Text(
                    value.toInt().toString(),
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
    // Construit ce qui s'affiche dans l'onglet Solaire.
    // Elle choisit quoi montrer : un message s'il n'y a pas de lieu, le rond de
    // chargement, l'erreur avec le bouton Réessayer, ou bien les résultats (les
    // deux champs, la production de l'année, le graphique et l'explication).
    // Reçoit : le lieu donné par AccueilPage et les données rangées par
    // _chargerEnsoleillement. Elle appelle productionMensuelle et productionAnnuelle.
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
              onPressed: _chargerEnsoleillement,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }

    if (_ensoleillement.isEmpty) {
      return const Center(child: Text('Aucune donnée disponible.'));
    }

    List<double> mensuelle = productionMensuelle(_puissanceKwc, _ensoleillement);
    double annuelle = productionAnnuelle(mensuelle);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controleurPuissance,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Puissance (kWc)',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (texte) {
                    _controleurSurface.clear();
                    double? valeur = double.tryParse(texte.replaceAll(',', '.'));
                    if (valeur != null && valeur > 0) {
                      setState(() {
                        _puissanceKwc = valeur;
                      });
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _controleurSurface,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Surface (m²)',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (texte) {
                    _controleurPuissance.clear();
                    double? valeur = double.tryParse(texte.replaceAll(',', '.'));
                    if (valeur != null && valeur > 0) {
                      setState(() {
                        _puissanceKwc = puissanceDepuisSurface(valeur);
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Puissance utilisée : ${_puissanceKwc.toStringAsFixed(1).replaceAll('.', ',')} kWc',
          ),
          const SizedBox(height: 16),
          Text(
            'Production estimée : ${annuelle.toStringAsFixed(0)} kWh par an',
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 16),
          const Text('Production par mois'),
          const SizedBox(height: 8),
          _construireGraphique(mensuelle),
                    const SizedBox(height: 16),
          ExpansionTile(
            title: const Text('Comment est calculé ce résultat ?'),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            childrenPadding: const EdgeInsets.all(12),
            children: [
              const Text(
                'Production du mois = puissance (kWc) × soleil reçu '
                '(kWh/m²/jour) × nombre de jours × ratio de performance.',
              ),
              const SizedBox(height: 8),
              Text(
                'Ratio de performance : $ratioPerformance. Il tient compte des '
                'pertes (chaleur, onduleur, câbles, poussière).',
              ),
              const SizedBox(height: 8),
              Text(
                'Surface → puissance : 1 m² ≈ $rendementModule kWc '
                '(rendement des panneaux de ${(rendementModule * 100).round()} %).',
              ),
              const SizedBox(height: 8),
              const Text(
                'Limites : le soleil est mesuré sur une surface horizontale, '
                'sans ombre ni orientation. Un toit incliné vers le sud '
                'produit un peu plus.',
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Source : NASA POWER, paramètre ALLSKY_SFC_SW_DWN '
            '(moyenne sur plusieurs années).',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}