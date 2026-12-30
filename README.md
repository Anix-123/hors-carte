# Hors-Carte

Application mobile Flutter (Dart) de cartographie hors ligne : cadrez une zone, téléchargez sa carte, puis retrouvez votre position GPS exacte sur le terrain, sans réseau.

## Fonctionnalités

- Carte vectorielle MapLibre, style OpenFreeMap Liberty, sans clé d'API.
- Téléchargement d'une zone précise : cadre de sélection, nom de zone, zoom 12-17, estimation tuiles et taille.
- Hors ligne réel sur Android et iOS : tuiles, polices et icônes stockés dans la base MapLibre.
- Gestion des zones : liste, taille, état, affichage sur carte, suppression.
- Position exacte : lat/lon décimales, DMS, précision, altitude, vitesse, cap, heure.
- Réseau : indicateur en ligne / hors ligne.
- Interface française, polices embarquées.

## Choix techniques

- Flutter 3.50.4 / Dart 3.14.4.
- maplibre_gl 0.28.1, geolocator 14, connectivity_plus 7.
- OpenFreeMap pour tuiles et style.

## Limites fournisseur

- au plus 3 000 tuiles et 50 Mo par zone ;
- au plus 4 requêtes simultanées ;
- User-Agent propre à l'application.

## Prérequis

- Flutter 3.44+, Dart 3.12+.
- Android : SDK 24 min, JDK 21.
- iOS : iOS 15.5 min, Xcode 15+.

## Lancer

```bash
flutter pub get
flutter run
flutter analyze
flutter test
```

## Signature Android

La version release est signée avec une clé de publication locale. Fichiers privés non versionnés :
- android/key.properties
- android/app/upload-keystore.jks

## Téléchargement

L'APK signé est disponible dans la release v1.0.0 du dépôt.
