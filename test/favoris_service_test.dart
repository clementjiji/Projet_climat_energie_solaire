import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:projet_climat_energie_solaire/models/lieu.dart';
import 'package:projet_climat_energie_solaire/services/favoris_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const Lieu orleans = Lieu(
    nom: 'Orléans',
    nomComplet: 'Orléans, Loiret, France',
    latitude: 47.9030936,
    longitude: 1.9085115,
  );

  const Lieu paris = Lieu(
    nom: 'Paris',
    nomComplet: 'Paris, France',
    latitude: 48.8566,
    longitude: 2.3522,
  );

  test('Chargement sans favori enregistre', () async {
    FavorisService service = FavorisService();

    List<Lieu> favoris = await service.chargerFavoris();

    expect(favoris.length, 0);
  });

  test('Sauvegarde et recuperation d un favori', () async {
    FavorisService service = FavorisService();

    List<Lieu> favoris = [orleans];

    await service.sauvegarderFavoris(favoris);

    List<Lieu> favorisCharges = await service.chargerFavoris();

    expect(favorisCharges.length, 1);

    expect(favorisCharges[0].nom, orleans.nom);
    expect(favorisCharges[0].nomComplet, orleans.nomComplet);
    expect(favorisCharges[0].latitude, orleans.latitude);
    expect(favorisCharges[0].longitude, orleans.longitude);
  });

  test('Ajout de plusieurs favoris', () async {
    FavorisService service = FavorisService();

    await service.ajouterFavori(orleans);
    await service.ajouterFavori(paris);

    List<Lieu> favoris = await service.chargerFavoris();

    expect(favoris.length, 2);
    expect(favoris[0].nom, orleans.nom);
    expect(favoris[1].nom, paris.nom);
  });

  test('Verification d un favori existant', () {
    FavorisService service = FavorisService();

    List<Lieu> favoris = [orleans, paris];

    bool resultat = service.estFavori(paris, favoris);

    expect(resultat, true);
  });

  test('Verification d un favori absent', () {
    FavorisService service = FavorisService();

    List<Lieu> favoris = [orleans];

    bool resultat = service.estFavori(paris, favoris);

    expect(resultat, false);
  });

  test('Ajout d un favori en double', () async {
    FavorisService service = FavorisService();

    await service.ajouterFavori(orleans);
    await service.ajouterFavori(orleans);

    List<Lieu> favoris = await service.chargerFavoris();

    expect(favoris.length, 1);
    expect(favoris[0].nom, orleans.nom);
  });

  test('Suppression d un favori', () async {
    FavorisService service = FavorisService();

    await service.ajouterFavori(orleans);
    await service.ajouterFavori(paris);

    await service.supprimerFavori(orleans);

    List<Lieu> favoris = await service.chargerFavoris();

    expect(favoris.length, 1);
    expect(favoris[0].nom, paris.nom);
  });

  test('Suppression d un favori inexistant', () async {
    FavorisService service = FavorisService();

    await service.ajouterFavori(orleans);

    await service.supprimerFavori(paris);

    List<Lieu> favoris = await service.chargerFavoris();

    expect(favoris.length, 1);
    expect(favoris[0].nom, orleans.nom);
  });

  test('Suppression du dernier favori', () async {
    FavorisService service = FavorisService();

    await service.ajouterFavori(orleans);

    await service.supprimerFavori(orleans);

    List<Lieu> favoris = await service.chargerFavoris();

    expect(favoris.length, 0);
  });
}
