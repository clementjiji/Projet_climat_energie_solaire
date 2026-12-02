import 'package:flutter/material.dart';

import '../models/ensoleillement_mensuel.dart';
import '../models/lieu.dart';
import '../services/power_service.dart';
import '../utils/calcul_solaire.dart';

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

  @override
  void initState() {
    super.initState();
    _chargerEnsoleillement();
  }

  Future<void> _chargerEnsoleillement() async {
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
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Puissance (kWc)',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (texte) {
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
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Surface (m²)',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (texte) {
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
          Text('Puissance utilisée : ${_puissanceKwc.toStringAsFixed(1)} kWc'),
          const SizedBox(height: 16),
          Text(
            'Production estimée : ${annuelle.toStringAsFixed(0)} kWh par an',
            style: const TextStyle(fontSize: 20),
          ),
        ],
      ),
    );
  }
}