# Hors-Carte

Application mobile Flutter (Dart) de cartographie hors ligne : cadrez une zone, téléchargez sa carte, puis retrouvez votre position GPS exacte sur le terrain, sans réseau.

![Écran Carte avec position GPS](screenshots/preview-location.png)

## Fonctionnalités

- **Carte vectorielle** MapLibre, style OpenFreeMap Liberty, sans clé d’API.
- **Téléchargement d’une zone précise** : cadre de sélection sur la carte, nom de la zone, niveau de détail de 12 à 17, estimation du nombre de tuiles et de la taille.
- **Hors ligne réel sur Android et iOS** : les tuiles, polices et icônes de la zone sont stockées dans la base MapLibre de l’appareil, avec pause, reprise, annulation et suivi de progression.
- **Gestion des zones** : liste, taille, état, affichage sur la carte et suppression avec confirmation.
- **Position exacte** : latitude et longitude décimales, degrés/minutes/secondes, précision en mètres, altitude, vitesse, cap et heure de mise à jour.
- **Point GPS sur la carte** : point bleu et cercle de précision à l’échelle réelle, recentrage au-dessus de la carte d’information.
- **Réseau** : indicateur en ligne / hors ligne et message quand la connexion change.
- **Interface française**, responsive, avec polices embarquées (Barlow, Barlow Condensed, DM Mono) pour un rendu identique hors ligne.

| Sélection de zone | Téléchargement | Mes zones |
| --- | --- | --- |
| ![Sélection](screenshots/preview-selection.png) | ![Téléchargement](screenshots/preview-download.png) | ![Zones](screenshots/preview-zones.png) |

## Choix techniques

- Flutter 3.50.4 / Dart 3.14.4, cible Android, iOS et Web.
- `maplibre_gl` 0.28.1 : carte vectorielle native et API de régions hors ligne.
- `geolocator` 14 : autorisations, flux GPS haute précision, réglages système.
- `connectivity_plus` 7 : état du réseau.
- OpenFreeMap pour les tuiles et le style : <https://openfreemap.org>. Les données viennent d’OpenStreetMap.
- Aucun compte, aucune clé d’API, aucun envoi de position à un serveur.

### Limites du fournisseur de tuiles

Les [conditions d’OpenFreeMap](https://openfreemap.org/tos) autorisent le téléchargement hors ligne si chaque zone respecte :

- au plus 3 000 tuiles et 50 Mo ;
- au plus 4 requêtes simultanées ;
- un User-Agent propre à l’application.

L’application applique la limite de tuiles via MapLibre, règle la concurrence à 4, bloque les zones qui dépassent le plafond estimé et envoie `HorsCarte/1.0 (app.horscarte.hors_carte)` comme User-Agent. Le serveur `tile.openstreetmap.org` n’est jamais utilisé pour le téléchargement.

## Prérequis

- Flutter 3.44 ou plus récent (testé avec 3.50.4) et Dart 3.12 ou plus récent.
- **Android** : SDK 24 minimum, JDK 21 pour compiler (exigence de `maplibre_gl` 0.28).
- **iOS** : iOS 15.5 minimum, Xcode 15 ou plus récent.
- **Web** : navigateur compatible WebGL2.

## Lancer le projet

```bash
flutter pub get
flutter run
```

Vérifications :

```bash
flutter analyze
flutter test
```

Construire les paquets :

```bash
flutter build apk --release
flutter build ios --release   # sur macOS avec Xcode
flutter build web --release
```

## Signature Android

La version release est signée avec une clé de publication locale, et non avec la clé de débogage. Les fichiers privés ne sont pas versionnés :

- `android/key.properties` : alias, mots de passe et nom du fichier de clé ;
- `android/app/upload-keystore.jks` : clé de signature RSA 4096.

Sauvegardez ces deux fichiers dans un lieu sûr et privé. Sans cette clé, il est impossible de publier une mise à jour avec la même identité. Ne partagez que l’APK. Si `android/key.properties` est absent, la compilation release s’arrête avec un message explicite.

### Workflow GitHub Actions

Le workflow `.github/workflows/release-apk.yml` compile l’APK release signé, vérifie sa signature et l’attache à la release GitHub. Il se lance quand une release est publiée, ou à la demande depuis l’onglet **Actions** (workflow « Release APK signé », tag `v1.0.0` par défaut).

Ajoutez ces secrets dans **Settings → Secrets and variables → Actions** :

| Secret | Contenu |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Fichier `upload-keystore.jks` encodé en base64 (`base64 -w0 android/app/upload-keystore.jks`) |
| `ANDROID_KEY_ALIAS` | Valeur de `keyAlias` |
| `ANDROID_KEYSTORE_PASSWORD` | Valeur de `storePassword` |
| `ANDROID_KEY_PASSWORD` | Valeur de `keyPassword` |

La clé n’est jamais versionnée : elle est restaurée temporairement sur le runner, puis supprimée avec la machine virtuelle.

## Utiliser le hors-ligne

1. Ouvrir l’onglet **Carte** et se placer sur la zone à emporter.
2. Appuyer sur **Télécharger la zone**, déplacer la carte pour cadrer, puis appuyer sur **Choisir cette zone**.
3. Choisir un nom et un niveau de détail. Le nombre de tuiles et la taille estimée se mettent à jour ; le bouton se désactive si la zone dépasse les limites.
4. Télécharger. La feuille peut être mise en arrière-plan ou mise en pause ; la progression reste visible sur la carte et dans **Mes zones**.
5. Une fois la zone prête, activer le mode avion, ouvrir **Mes zones**, appuyer sur **Afficher**, puis sur **Me localiser**.

## Structure

```text
lib/
  app.dart, main.dart          Point d’entrée, thème, vitrine Web
  app_config.dart              Style de carte, zoom, constantes
  state/
    app_controller.dart        GPS, caméra, zones, téléchargements, réseau
    app_scope.dart             Injection légère de l’état (InheritedNotifier)
  services/
    location_service.dart      Passerelle geolocator
    offline_service.dart       Passerelle régions hors ligne MapLibre
  screens/
    home_shell.dart            Navigation et feuille modale
    map_screen.dart            Carte, position, sélection de zone
    zones_screen.dart          Liste et gestion des zones
  widgets/
    position_card.dart         Coordonnées et métriques GPS
    download_sheet.dart        Configuration et suivi du téléchargement
    brand_mark.dart            Boussole et signature visuelle
  models/, utils/, theme/
test/core_logic_test.dart      Calcul de tuiles, limites, coordonnées, GeoJSON
```

## Web et mobile

- **Android / iOS** : téléchargement hors ligne complet. La carte de position utilise le GPS de l’appareil.
- **Web** : carte, sélection de zone, feuille de téléchargement (avec message explicite) et géolocalisation du navigateur fonctionnent. MapLibre GL JS n’a pas d’API de régions hors ligne : le bouton d’enregistrement est donc désactivé dans le navigateur.
- Sur un écran large, la version Web présente l’application dans un cadre de téléphone ; sur un écran étroit, elle occupe tout l’espace.

## Vie privée

Les coordonnées GPS restent sur l’appareil et ne sont jamais envoyées par l’application. Comme pour toute carte en ligne, le serveur de tuiles voit la zone consultée et l’adresse IP du client. Les tuiles téléchargées restent dans le stockage privé de l’application.

## Crédits

- Données cartographiques © les contributeurs OpenStreetMap.
- Tuiles et style : [OpenFreeMap](https://openfreemap.org) (© OpenMapTiles).
- Polices : Barlow et Barlow Condensed (SIL OFL), DM Mono (SIL OFL), via Google Fonts.
