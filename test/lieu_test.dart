import 'package:flutter_test/flutter_test.dart';
import 'package:projet_climat_energie_solaire/models/lieu.dart';

void main() {
  test('Conversion des donnees Nominatim en lieu', () {
    Map<String, dynamic> json = {
      'name': 'Orléans',
      'display_name': 'Orléans, Loiret, France',
      'lat': '47.9030936',
      'lon': '1.9085115',
    };

    Lieu lieu = Lieu.fromNominatim(json);

    expect(lieu.nom, 'Orléans');
    expect(lieu.nomComplet, 'Orléans, Loiret, France');
    expect(lieu.latitude, 47.9030936);
    expect(lieu.longitude, 1.9085115);
  });
  test('Conversion avec un nom vide', () {
    Map<String, dynamic> json = {
      'name': '',
      'display_name': 'Orléans, Loiret, France',
      'lat': '47.9030936',
      'lon': '1.9085115',
    };

    Lieu lieu = Lieu.fromNominatim(json);

    expect(lieu.nom, 'Orléans, Loiret, France');
  });
  test('Conversion du lieu en JSON', () {
    Lieu lieu = Lieu(
      nom: 'Orléans',
      nomComplet: 'Orléans, Loiret, France',
      latitude: 47.9030936,
      longitude: 1.9085115,
    );

    Map<String, dynamic> json = lieu.toJson();

    expect(json['nom'], 'Orléans');
    expect(json['nomComplet'], 'Orléans, Loiret, France');
    expect(json['latitude'], 47.9030936);
    expect(json['longitude'], 1.9085115);
  });
  test('Reconstruction d un lieu sauvegarde', () {
    Map<String, dynamic> json = {
      'nom': 'Orléans',
      'nomComplet': 'Orléans, Loiret, France',
      'latitude': 47.9030936,
      'longitude': 1.9085115,
    };

    Lieu lieu = Lieu.fromJson(json);

    expect(lieu.nom, 'Orléans');
    expect(lieu.nomComplet, 'Orléans, Loiret, France');
    expect(lieu.latitude, 47.9030936);
    expect(lieu.longitude, 1.9085115);
  });
}
