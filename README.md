# Climat et énergie solaire

Projet Flutter réalisé en binôme en M1 ARIAS à l’Université d’Orléans.

## Lancer l’application

Il faut avoir installé Flutter et le SDK Android. Démarrer un émulateur ou brancher un téléphone Android, puis ouvrir un terminal à la racine du projet.

Pour l’onglet Feux, demander une [clé gratuite sur NASA FIRMS](https://firms.modaps.eosdis.nasa.gov/api/map_key) et remplacer `VOTRE_CLE` dans la commande.

```bash
flutter pub get
flutter run --dart-define=FIRMS_MAP_KEY=VOTRE_CLE
```

Sans clé, on peut lancer les trois autres onglets avec `flutter run`.

## Tests et vérification du code

Pour vérifier le code et exécuter les tests :

```bash
flutter analyze
flutter test
```

Les 51 tests passent avec succès.

## API utilisées

- Nominatim pour rechercher une ville ou retrouver l’adresse d’un point sur la carte.
- OpenStreetMap pour afficher les cartes.
- NASA POWER pour les températures et l’ensoleillement.
- [CRE via data.gouv.fr](https://explore.data.gouv.fr/fr/resources/c13d05e5-9e55-4d03-bf7e-042a2ade7e49) pour le prix du kWh.
- NASA FIRMS pour les détections de feux.

Pour le Web, NASA POWER et l’API de data.gouv.fr autorisent les requêtes CORS. Le CSV de la CRE les bloque. Les autres services restent à vérifier sur navigateur.

## Calculs et hypothèses

**Climat**

Pour calculer le réchauffement, on prend la température moyenne des 10 dernières années complètes et on retire celle de 1981 à 1990.

**Solaire**

On prend un rendement de 20 %, donc 15 m² de panneaux correspondent à 3 kWc. Si la puissance est déjà renseignée, on l’utilise directement.

Pour chaque mois, on multiplie la puissance par l’ensoleillement journalier, le nombre de jours et 0,8 pour tenir compte des pertes. On additionne ensuite les 12 mois. On ne tient pas compte de la pente du toit ni de son orientation.

**Rentabilité**

On part de 2 500 €/kWc, le prix donné dans le sujet pour 2026. L’utilisateur peut saisir son propre devis.

On estime les gains sur 25 ans avec une [baisse de production de 0,5 % par an](https://docs.nrel.gov/docs/fy12osti/51664.pdf). Par défaut, on consomme 50 % de la production. Pour chaque kWh consommé sur place, on économise le prix du kWh au tarif Base 6 kVA. On garde un prix de revente fixe de [0,011 €/kWh](https://www.legifrance.gouv.fr/codes/article_lc/LEGIARTI000054206561/2026-06-05) pour le surplus.

On peut modifier la part consommée et la hausse annuelle du prix de l’électricité (de 0 à 5 %). L’installation est amortie quand les gains cumulés atteignent son coût.

**Feux**

On recherche les détections dans un rectangle autour du lieu choisi, par périodes de 5 jours maximum. Un même incendie peut être détecté plusieurs fois.
