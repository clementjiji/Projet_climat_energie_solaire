# Climat et énergie solaire

Application Flutter du module Développement multiplateforme (M1, Université d'Orléans).
Elle répond à quatre questions pour un lieu choisi : réchauffement depuis 1981, production solaire d'un toit, rentabilité de l'installation et feux détectés par satellite.

## Installation

### Versions utilisées

| Outil | Version |
|---|---|
| Flutter | 3.50.0 (canal stable) |
| Dart | 3.14.0 (installé avec Flutter) |
| Android Studio | 2026.2 |
| Android SDK Platform | 36 |
| Android SDK Build-Tools | 36.1.0 |
| Émulateur | Pixel, API 36 |

Gradle (9.7.1) et l'Android Gradle Plugin (9.1.1) sont déjà configurés dans le projet. Ils se téléchargent tout seuls au premier lancement.

Java n'est pas à installer : Flutter utilise celui fourni avec Android Studio.

### Étapes

1. **Installer Flutter 3.50.0** : https://docs.flutter.dev/get-started/install
   Vérifier avec `flutter --version`.
2. **Installer Android Studio** : https://developer.android.com/studio
   Au premier lancement, accepter l'installation du SDK Android.
3. **Compléter le SDK.** Dans Android Studio, ouvrir Settings → Languages & Frameworks → Android SDK.
   - Onglet *SDK Platforms* : cocher Android 36.
   - Onglet *SDK Tools* : cocher Build-Tools, Command-line Tools, Emulator et Platform-Tools.
4. **Accepter les licences** dans un terminal :
   ```
   flutter doctor --android-licenses
   ```
5. **Créer un émulateur.** Dans Android Studio : More Actions → Virtual Device Manager → créer un Pixel avec l'API 36.
6. **Vérifier l'installation :**
   ```
   flutter doctor
   ```
   La ligne *Android toolchain* doit afficher ✓.

### Lancer l'application

Dans le dossier du projet :

```
flutter pub get
flutter emulators --launch Pixel_API_36
flutter run
```

- `flutter pub get` télécharge les paquets. Relancez-le après chaque `git pull` qui modifie `pubspec.yaml`.
- Remplacez `Pixel_API_36` par le nom de votre émulateur (`flutter emulators` affiche la liste).
- Attendez que l'émulateur ait fini de démarrer avant `flutter run`.

### Problèmes fréquents

| Problème | Solution |
|---|---|
| Tout le code est souligné en rouge dans VS Code | Lancer `flutter pub get`. |
| Android n'apparaît pas dans `flutter run` | L'émulateur n'est pas démarré. Le lancer d'abord. |
| Erreur « Android Gradle Plugin version … is lower than Flutter's minimum » | Faire `git pull` : la version est corrigée dans `android/settings.gradle.kts`. |

## Travailler avec Git

1. **Avant de commencer :** `git pull`.
2. **Si `pubspec.yaml` a changé :** `flutter pub get`.
3. **Pendant le travail :** committez souvent, avec un message clair.
4. **À la fin :** `git push`.

Chacun travaille dans ses propres fichiers. Avant de modifier `main.dart` ou `pubspec.yaml`, prévenez l'autre pour éviter les conflits.
