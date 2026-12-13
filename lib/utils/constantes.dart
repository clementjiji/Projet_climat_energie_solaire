//Pour le calcule production du mois

const double ratioPerformance = 0.8; //ratio de performance du système photovoltaïque (pertes dues à l'onduleur, câblage, etc.)
const double rendementModule = 0.20; //rendement du module photovoltaïque (20% pour un module standard)
const List<int> joursParMois = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]; //nombre de jours par mois (en considérant une année non bissextile)

//prix moyen 2026 donné par le sujet
const double prixInstallationParKwc = 2500;
//tarif de rachat de l'arrêté du 1er juin 2026 (photovoltaique.info
const double tarifRachatSurplus = 0.011;
//usure habituelle des panneaux
const double degradationAnnuelle = 0.005;
//durée de vie de 25 ans.
const int dureeEtudeAnnees = 25;